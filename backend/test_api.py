import io
import json
import pytest
from fastapi.testclient import TestClient
from pypdf import PdfWriter
from pypdf.generic import DictionaryObject, NameObject, DecodedStreamObject
import main

client = TestClient(main.app)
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


@pytest.fixture
def authorized(monkeypatch):
    main.hits.clear()
    monkeypatch.setattr(main,'verify',lambda token:'student')
    monkeypatch.setenv('GEMINI_API_KEY','test-only')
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
    monkeypatch.delenv('GEMINI_API_KEY')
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


def test_signed_identity(monkeypatch):
    def lookup(url, headers, timeout):
        assert url == main.SUPABASE_URL+'/auth/v1/user'
        assert headers['apikey'] == main.PUBLISHABLE_KEY
        ok = headers['Authorization'] == 'Bearer valid'
        return main.httpx.Response(200 if ok else 401, json={'id':'student'},
                                   request=main.httpx.Request('GET',url))
    monkeypatch.setattr(main.httpx,'get',lookup)
    assert main.verify('valid') == 'student'
    with pytest.raises(ValueError):
        main.verify('invalid')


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
