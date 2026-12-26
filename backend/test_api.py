import asyncio
import base64
import io
import json
import threading
import time
import zlib

import pytest
from fastapi.testclient import TestClient
from pypdf import PdfWriter
from pypdf.generic import DictionaryObject, NameObject, DecodedStreamObject
import main

client = TestClient(main.app)
origin = 'https://app.example.com'
base = '/api/v1/ai/'
path = base+'materials/process'
headers = {'Authorization': 'Bearer eyJ.test.token'}
course = dict(courseId='c1', courseName='Science', resourceName='unit.pdf')
plan = dict(subjects=[dict(courseId='c1', name='Science', weak=[])], deadlines=[], slots=['2026-12-20T14:00:00'])
definition = dict(term='ATP', definition='Energy carrier')
section = dict(title='Cell', points=['Respiration'], definitions=[definition])
question = dict(questionText='Which molecule?', topic='Cell', options=['ATP','B','C','D'], correctAnswer=0, explanation='Energy carrier')
fixtures = {
    'Reply':dict(reply='Explanation'),
    'Schedule':dict(blocks=[dict(courseId='c1', topic='Review', priority='High')], priorities=['Exam']),
    'Notes':dict(documentTitle='Cell', shortNotes=[section], detailedNotes=[section]),
    'Summary':dict(documentTitle='Cell', shortSummary='Short', detailedSummary='Detailed', definitions=[definition], keyPoints=['ATP']),
    'Quiz':dict(topic='Cell', questions=[question])
}


def pdf(blank=False):
    writer = PdfWriter()
    page = writer.add_blank_page(300, 300)
    if not blank:
        font = DictionaryObject({NameObject('/Type'):NameObject('/Font'), NameObject('/Subtype'):NameObject('/Type1'), NameObject('/BaseFont'):NameObject('/Helvetica')})
        page[NameObject('/Resources')] = DictionaryObject({NameObject('/Font'):DictionaryObject({NameObject('/F1'):font})})
        stream = DecodedStreamObject()
        stream.set_data(b'BT /F1 12 Tf 20 200 Td (Cell respiration) Tj ET')
        page[NameObject('/Contents')] = stream
    out = io.BytesIO()
    writer.write(out)
    return out.getvalue()


@pytest.fixture(scope='module', autouse=True)
def server():
    # Starts the app the way uvicorn does, with a key that cannot reach Gemini.
    with pytest.MonkeyPatch.context() as environment:
        environment.setenv('GEMINI_API_KEY','test-only')
        with client:
            yield


@pytest.fixture(autouse=True)
def fresh(monkeypatch):
    # A database without plans, and no payments, whatever backend/.env holds.
    async def no_plans(token):
        return None
    monkeypatch.setattr(main,'read_plan',no_plans)
    monkeypatch.setattr(main,'SAFEPAY',None)
    main.hits.clear()
    main.running.clear()


@pytest.fixture
def authorized(monkeypatch):
    async def student(token):
        return 'student'
    monkeypatch.setattr(main,'verify',student)
    async def generate(self, *, model, contents, config):
        assert model == main.MODEL
        name = config.response_json_schema['title']
        if name == 'Summary':
            assert 'Cell respiration' in json.loads(contents)['source']
        return type('Response',(),{'text':json.dumps(fixtures[name])})
    from google.genai.models import AsyncModels
    monkeypatch.setattr(AsyncModels,'generate_content',generate)


@pytest.mark.parametrize('route',['chat','study-plan','materials/process'])
def test_no_auth(route):
    assert client.post(base+route).status_code == 401
    assert client.post(base+route,headers={'Authorization':'Bearer invalid'}).status_code == 401


@pytest.mark.parametrize('language',['English','Urdu','Roman Urdu'])
def test_chat(authorized,language):
    assert client.post(base+'chat',headers=headers,json=dict(message='Explain',language=language)).json()==fixtures['Reply']


def test_plan(authorized):
    assert client.post(base+'study-plan',headers=headers,json=plan).json()==fixtures['Schedule']
    assert client.post(base+'study-plan',headers=headers,json={**plan,'slots':plan['slots']*2}).status_code==422


@pytest.mark.parametrize('mode,key',[('summary','shortSummary'),('notes','shortNotes'),('mcq','questions')])
def test_material(authorized,mode,key):
    response=client.post(path,headers=headers,data=dict(**course,mode=mode,questionCount=1),files={'file':('unit.pdf',pdf(),'application/pdf')})
    assert response.status_code==200, response.text
    assert response.json()[key] and response.json()['courseId']=='c1'


def test_topics(authorized):
    for mode in ['notes','mcq']:
        assert client.post(path,headers=headers,data=dict(**course,mode=mode,questionCount=1,topic='ATP')).status_code==200


def test_errors(authorized,monkeypatch):
    for data in [{'message':' '},{'message':'x','uid':'another'}]:
        assert client.post(base+'chat',headers=headers,json=data).status_code==422
    for content,status in [(pdf(True),422),(b'corrupt',422),(b'',413),(b'x'*(main.MAX_PDF+1),413)]:
        assert client.post(path,headers=headers,data=dict(**course,mode='summary'),files={'file':('file.pdf',content,'application/pdf')}).status_code==status
    monkeypatch.setattr(main.shared,'gemini',None)
    assert client.post(base+'chat',headers=headers,json={'message':'Explain'}).status_code==503
    monkeypatch.setattr(main,'RATE',1)
    assert client.post(base+'chat',headers=headers,json={'message':'Explain'}).status_code==429


def test_notes_provider_limits():
    schema = main.provider_schema(main.s.Notes)
    assert 'maxItems' not in schema['properties']['shortNotes']
    assert 'maxItems' not in schema['$defs']['Section']['properties']['points']
    with pytest.raises(main.ValidationError):
        main.s.Notes.model_validate(dict(documentTitle='Test', shortNotes=[section]*16,
                                        detailedNotes=[section]))


def test_invalid_output(authorized,monkeypatch):
    monkeypatch.setitem(fixtures,'Quiz',dict(topic='Cell',questions=[{**question,'correctAnswer':4}]))
    assert client.post(path,headers=headers,data=dict(**course,mode='mcq',questionCount=1,topic='ATP')).status_code==502


def token(**changes):
    claims = dict(iss=main.SUPABASE_URL+'/auth/v1', aud='authenticated', exp=time.time()+600, sub='student')
    claims.update(changes)
    def part(data):
        return base64.urlsafe_b64encode(json.dumps(data).encode()).decode().rstrip('=')
    return f"{part(dict(alg='ES256'))}.{part(claims)}.signature"


@pytest.fixture
def accounts(monkeypatch):
    """Stands in for the Supabase user endpoint. Change [answer] to change what it says."""
    answer = dict(status=200, json=dict(id='student'))
    calls = []
    async def lookup(url, headers):
        calls.append(url)
        assert url == main.SUPABASE_URL+'/auth/v1/user'
        assert headers['apikey'] == main.PUBLISHABLE_KEY
        return main.httpx.Response(answer['status'], json=answer['json'], request=main.httpx.Request('GET',url))
    monkeypatch.setattr(main.shared.http,'get',lookup)
    answer['calls'] = calls
    return answer


def sign_in(value):
    return asyncio.run(main.verify(value))


def test_signed_identity(accounts):
    assert sign_in(token()) == 'student'
    accounts.update(status=403, json={})
    with pytest.raises(ValueError):
        sign_in(token())
    assert len(accounts['calls']) == 2


@pytest.mark.parametrize('changes',[
    dict(exp=time.time()-3600), dict(exp=time.time()-1), dict(exp=float('nan')), dict(exp=float('inf')), dict(exp=None), dict(exp='soon'), dict(aud='anon'), dict(aud=None),
    dict(iss='https://other.supabase.co/auth/v1'), dict(iss=None)])
def test_unusable_token(accounts, changes):
    with pytest.raises(ValueError):
        sign_in(token(**changes))
    assert not accounts['calls']


@pytest.mark.parametrize('value',['eyJ', 'eyJ.x', 'eyJ.%%%.x', 'eyJ.W10.x', 'eyJ.bnVsbA.x', 'eyJ.\udcff.x'])
def test_malformed_token(accounts, value):
    with pytest.raises(ValueError):
        sign_in(value)
    assert not accounts['calls']


@pytest.mark.parametrize('user',[{}, dict(id='somebody else'), dict(id='student', is_anonymous=True)])
def test_wrong_account(accounts, user):
    accounts['json'] = user
    with pytest.raises(ValueError):
        sign_in(token())


def test_rejected_and_unreachable_accounts(accounts):
    def status():
        return client.post(base+'chat', headers={'Authorization':'Bearer '+token()}, json={'message':'x'}).status_code
    accounts['status'] = 401
    assert status() == 401
    accounts['status'] = 500
    assert status() == 503


@pytest.mark.parametrize('status',[429,504])
def test_provider_error(authorized, monkeypatch, status):
    async def unavailable(*args, **kwargs):
        if status == 504:
            raise TimeoutError()
        error = RuntimeError()
        error.code = 429
        raise error
    monkeypatch.setattr(main.genai.models.AsyncModels, 'generate_content', unavailable)
    assert client.post(base+'chat', headers=headers, json={'message':'Help'}).status_code == status


@pytest.mark.parametrize('failures,status',[(1,200),(99,503)])
def test_busy_provider(authorized, monkeypatch, failures, status):
    calls = []
    async def busy(*args, **kwargs):
        calls.append(1)
        if len(calls) <= failures:
            error = RuntimeError()
            error.code = 503
            raise error
        return type('Response',(),{'text':json.dumps(fixtures['Reply'])})
    monkeypatch.setattr(main, 'BUSY_DELAYS', (0, 0))
    monkeypatch.setattr(main.genai.models.AsyncModels, 'generate_content', busy)
    response = client.post(base+'chat', headers=headers, json={'message':'Help'})
    assert response.status_code == status
    assert len(calls) == min(failures+1, 3)
    if status == 503:
        assert 'busy' in response.json()['detail']


# --- Limits -----------------------------------------------------------------

def ask(**changes):
    return client.post(base+'chat', headers=headers, json={'message':'Help', **changes})


def test_minute_and_daily_limit(authorized, monkeypatch):
    monkeypatch.setattr(main, 'RATE', 2)
    monkeypatch.setattr(main, 'DAILY', 3)
    assert [ask().status_code for _ in range(3)] == [200, 200, 429]
    # A minute later the student may go on, up to the limit of the day.
    main.hits['student'] = main.deque(moment-61 for moment in main.hits['student'])
    assert ask().status_code == 200
    blocked = ask()
    assert blocked.status_code == 429 and 'Daily' in blocked.json()['detail']
    # A day later nothing is left of it.
    main.hits['student'] = main.deque(moment-main.DAY for moment in main.hits['student'])
    assert ask().status_code == 200
    assert len(main.hits['student']) == 1


def test_limits_are_separate_for_each_student(authorized, monkeypatch):
    monkeypatch.setattr(main, 'RATE', 1)
    assert [ask().status_code, ask().status_code] == [200, 429]
    async def another(token):
        return 'another'
    monkeypatch.setattr(main, 'verify', another)
    assert ask().status_code == 200


def test_requests_at_the_same_time(authorized, monkeypatch):
    waiting = threading.Semaphore(0)
    release = threading.Event()
    async def slow(*args, **kwargs):
        waiting.release()
        while not release.is_set():
            await asyncio.sleep(.01)
        return type('Response',(),{'text':json.dumps(fixtures['Reply'])})
    monkeypatch.setattr(main.genai.models.AsyncModels, 'generate_content', slow)
    results = []
    threads = [threading.Thread(target=lambda: results.append(ask().status_code)) for _ in range(2)]
    for thread in threads:
        thread.start()
        assert waiting.acquire(timeout=5)
    third = ask()
    release.set()
    for thread in threads:
        thread.join(5)
    assert third.status_code == 429 and 'finish' in third.json()['detail']
    assert results == [200, 200]
    assert not main.running
    assert ask().status_code == 200


def test_full_server(authorized, monkeypatch):
    monkeypatch.setattr(main, 'capacity', asyncio.Semaphore(0))
    assert ask().status_code == 429
    assert not main.hits


def test_stalled_request(authorized, monkeypatch):
    async def stalled(*args, **kwargs):
        await asyncio.sleep(5)
    monkeypatch.setattr(main, 'TIMEOUT', -59.8)
    monkeypatch.setattr(main, 'over_limit', lambda uid: None)
    monkeypatch.setattr(main, 'generate', stalled)
    assert ask().status_code == 408
    assert not main.running


# --- Requests ---------------------------------------------------------------

def test_request_size_and_type(authorized):
    big = 'x'*(main.MAX_JSON+1)
    assert ask(message=big).status_code == 413
    # Only an uploaded PDF may be large, and only where PDFs are expected.
    form = {**headers, 'Content-Type':'multipart/form-data; boundary=x'}
    assert client.post(base+'chat', headers=form, content=big).status_code == 413
    assert client.post(base+'chat', headers=headers, content=iter([b'{"message":"x"}'])).status_code == 413
    assert client.post(base+'chat', headers={**headers,'Content-Type':'text/plain'}, content='{"message":"x"}').status_code == 415
    assert client.post(base+'chat', headers={**headers,'Content-Type':'application/json'}, content='{').status_code == 422
    assert client.get(base+'chat', headers={**headers,'Content-Length':'0'}).status_code == 405
    assert client.post('/api/v1/admin', headers=headers, json={}).status_code == 404
    for hidden in ['/docs', '/redoc', '/openapi.json']:
        assert client.get(hidden).status_code == 401


def encrypted():
    writer = PdfWriter(io.BytesIO(pdf()))
    writer.encrypt('secret', algorithm='RC4-128')
    out = io.BytesIO()
    writer.write(out)
    return out.getvalue()


def many_pages():
    writer = PdfWriter()
    for _ in range(101):
        writer.add_blank_page(10, 10)
    out = io.BytesIO()
    writer.write(out)
    return out.getvalue()


def unpacks_to_200_mb():
    packed = zlib.compress(b'BT (x) Tj ET ' * (200*1024*1024//13), 9)
    body = (b'%%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n'
            b'3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 9 9]/Contents 4 0 R>>endobj\n'
            b'4 0 obj<</Length %d/Filter/FlateDecode>>stream\n' % len(packed)) + packed + b'\nendstream endobj\n'
    return body + b'trailer<</Root 1 0 R>>\n%%EOF'


@pytest.mark.parametrize('content',[encrypted, many_pages, unpacks_to_200_mb, lambda: b'%PDF-1.4\n'+b'\x00'*5000+b'%%EOF',
                                    lambda: b'<html>%PDF-</html>%%EOF'])
def test_hostile_pdf(authorized, content):
    response = client.post(path, headers=headers, data=dict(**course,mode='summary'),
                           files={'file':('file.pdf',content(),'application/pdf')})
    assert response.status_code == 422, response.text
    assert ask().status_code == 200


def test_upload_details(authorized):
    def upload(name='unit.pdf', kind='application/pdf', **fields):
        return client.post(path, headers=headers, data={**course,'mode':'summary',**fields}, files={'file':(name,pdf(),kind)})
    # The name is never used as a path on the server.
    assert upload('../../main.py.pdf').status_code == 200
    assert upload('unit.exe').status_code == 415
    assert upload(kind='text/html').status_code == 415
    assert upload(topic='ATP').status_code == 415
    assert upload(uid='another').status_code == 422
    assert upload(questionCount=21).status_code == 422
    assert upload(mode='delete').status_code == 422
    two = [('file',('a.pdf',pdf(),'application/pdf')),('file',('b.pdf',pdf(),'application/pdf'))]
    assert client.post(path, headers=headers, data=dict(**course,mode='summary'), files=two).status_code == 400


def test_pdf_process_gets_no_secrets(authorized, monkeypatch):
    seen = {}
    run = main.subprocess.run
    def spy(*args, **options):
        seen.update(options['env'])
        return run(*args, **options)
    monkeypatch.setattr(main.subprocess, 'run', spy)
    assert 'Cell respiration' in main.read_pdf(pdf(), 100)
    assert seen and not [name for name in seen if any(word in name for word in ('KEY', 'SUPABASE', 'GEMINI', 'SAFEPAY'))]


# --- Answers ----------------------------------------------------------------

def test_errors_reveal_nothing(authorized, monkeypatch, capfd):
    lines = []
    monkeypatch.setattr(main.log, 'log', lambda level, line: lines.append(line))
    async def broken(*args, **kwargs):
        raise RuntimeError('internal-detail /srv/app')
    monkeypatch.setattr(main.genai.models.AsyncModels, 'generate_content', broken)
    answer = ask(message='private question')
    assert answer.status_code == 502
    monkeypatch.setattr(main, 'generate', broken)
    crash = ask(message='private question')
    assert crash.status_code == 500 and crash.json() == {'detail':'Could not process request.'}
    client.get('/private-name', headers=headers)
    written = ''.join([*capfd.readouterr(), *lines])
    assert 'gemini failure' in written and 'request failed' in written
    for text in [answer.text, crash.text, written]:
        assert 'internal-detail' not in text and 'private' not in text and 'eyJ' not in text and 'test-only' not in text


def test_log_and_headers(authorized, monkeypatch):
    lines = []
    monkeypatch.setattr(main.log, 'log', lambda level, line: lines.append(json.loads(line)))
    response = ask()
    assert response.headers['x-content-type-options'] == 'nosniff'
    assert response.headers['cache-control'] == 'no-store'
    assert 'strict-transport-security' not in response.headers
    [line] = lines
    assert line['event'] == 'request' and line['status'] == 200 and line['path'] == base+'chat'
    assert line['id'] == response.headers['x-request-id']
    assert 'student' not in json.dumps(line)


def test_health_and_readiness(monkeypatch):
    assert client.get('/health').json() == {'status':'ok'}
    status = [200]
    calls = []
    async def lookup(url, headers):
        calls.append(url)
        if not status[0]:
            raise main.httpx.ConnectError('down')
        return main.httpx.Response(status[0])
    monkeypatch.setattr(main.shared.http, 'get', lookup)
    main.shared.ready = (float('-inf'), False)
    assert client.get('/ready').json() == {'ready':True, 'geminiConfigured':True, 'accountService':True}
    client.get('/ready')
    assert len(calls) == 1
    status[0] = 0
    main.shared.ready = (float('-inf'), False)
    assert client.get('/ready').status_code == 503
    main.shared.ready = (float('-inf'), False)
    monkeypatch.setattr(main.shared, 'gemini', None)
    assert client.get('/ready').json()['geminiConfigured'] is False


# --- Settings ---------------------------------------------------------------

def test_origins():
    assert main.read_origins('', True) == []
    assert main.read_origins(f' {origin}/ , https://b.example', True) == [origin, 'https://b.example']
    assert main.read_origins('http://localhost:7357', False) == ['http://localhost:7357']
    for text in ['*', 'https://*.example.com', 'app.example.com', 'https://a.example/path', 'null']:
        with pytest.raises(RuntimeError):
            main.read_origins(text, False)
    with pytest.raises(RuntimeError):
        main.read_origins('http://a.example', True)


def test_cors_only_for_known_websites(authorized):
    from fastapi import FastAPI
    from fastapi.middleware.cors import CORSMiddleware
    options = next(m.kwargs for m in main.app.user_middleware if m.cls is CORSMiddleware)
    assert not options.get('allow_credentials') and '*' not in options['allow_origins']
    site = FastAPI()
    site.add_middleware(CORSMiddleware, **{**options, 'allow_origins':main.read_origins(origin, True)})
    def preflight(source):
        return TestClient(site).options('/x', headers={'Origin':source,'Access-Control-Request-Method':'POST'})
    assert preflight(origin).headers['access-control-allow-origin'] == origin
    assert 'access-control-allow-origin' not in preflight('https://evil.example').headers


def test_bad_settings(monkeypatch):
    for value in ['0', '-1', 'ten', '1.5']:
        monkeypatch.setenv('REQUESTS_PER_MINUTE', value)
        with pytest.raises(RuntimeError):
            main.number('REQUESTS_PER_MINUTE', 10, 1, 1000)
    monkeypatch.setenv('REQUESTS_PER_MINUTE', '')
    assert main.number('REQUESTS_PER_MINUTE', 10, 1, 1000) == 10
    with pytest.raises(RuntimeError):
        main.read_supabase_url('http://project.supabase.co')
    assert main.read_supabase_url('http://127.0.0.1:54321/') == 'http://127.0.0.1:54321'


@pytest.mark.parametrize('url', ['https://localhost', 'https://127.0.0.1', 'https://a@b.com', 'https://a.com#bad'])
def test_production_origins(url):
    with pytest.raises(RuntimeError):
        main.read_supabase_url(url, True)
    with pytest.raises(RuntimeError):
        main.read_origins(url, True)


def test_unsupported_media_and_duplicates(authorized):
    assert client.post(base+'chat', headers=headers, content=b'{}').status_code == 415
    assert client.post(path, headers=headers, json={}).status_code == 415
    assert client.post(path, headers=headers, data=dict(**course,mode=['notes','mcq'],topic='ATP')).status_code == 422


def test_parallel_readiness(monkeypatch):
    calls = []
    async def lookup(*args, **kwargs):
        calls.append(1)
        await asyncio.sleep(.02)
        return main.httpx.Response(200)
    monkeypatch.setattr(main.shared.http, 'get', lookup)
    main.shared.ready = (float('-inf'), False)
    async def probe():
        results = await asyncio.gather(*(main.ready() for _ in range(12)))
        assert all(r.status_code == 200 for r in results)
    client.portal.call(probe)
    assert len(calls) == 1
