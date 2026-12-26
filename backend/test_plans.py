"""Plans and payments, against a stand-in for Supabase and Safepay."""
import io
import json
import re
import threading

import httpx
import pytest
from pypdf import PdfReader, PdfWriter

import main
import payments
from test_api import authorized, base, client, course, fixtures, fresh, headers, path, pdf, plan, server  # noqa: F401

read_plan = main.read_plan
STUDENT = '11111111-1111-4111-8111-111111111111'
PLANS = [
    dict(id='free', rank=0, month_price=0, semester_price=0, tutor=2, materials=1, study_plans=1, reports=0, pdf_pages=1, quiz_questions=10),
    dict(id='plus', rank=1, month_price=299, semester_price=1199, tutor=4, materials=3, study_plans=3, reports=0, pdf_pages=2, quiz_questions=20),
    dict(id='pro', rank=2, month_price=699, semester_price=2799, tutor=9, materials=9, study_plans=9, reports=1, pdf_pages=100, quiz_questions=20),
]
week = dict(quizzes=[dict(course='Physics', title='Cells', score=40)], weakTopics=['Cells'], finished=[], missed=[], upcoming=[], attendance=[])
report = dict(headline='A good week', summary='You worked hard.', wentWell=['Physics'], needsWork=['Cells'], nextSteps=['Revise'])


class World:
    """What Supabase and Safepay know, and every request they get."""

    def __init__(self):
        self.plan, self.usage, self.payments, self.trackers = 'free', {}, [], {}
        self.has_plans, self.down, self.calls = True, set(), []

    def __call__(self, request):
        place = request.url.path.rsplit('/', 1)[-1] if '/rpc/' in request.url.path else request.url.path
        self.calls.append((request.method, place))
        if place in self.down:
            return httpx.Response(500, json={})
        body = json.loads(request.content or b'null')
        if request.url.host == 'sandbox.api.getsafepay.com':
            assert request.headers['X-SFPY-MERCHANT-SECRET'] == 'safepay-secret'
            return self.safepay(request, body)
        assert str(request.url).startswith(main.SUPABASE_URL)
        key = request.headers['apikey']
        if place in ('my_plan', 'count_ai_use'):
            assert key == main.PUBLISHABLE_KEY and request.headers['Authorization'] == headers['Authorization']
            if not self.has_plans:
                return httpx.Response(404, json={'code': 'PGRST202'})
            if place == 'my_plan':
                return httpx.Response(200, json=dict(plan=self.plan, usage=self.usage, plans=PLANS))
            self.usage[body['category']] = self.usage.get(body['category'], 0) + 1
            return httpx.Response(204)
        assert key == 'sb_secret_test' and request.headers['Authorization'] == 'Bearer sb_secret_test'
        if place == 'activate_payment':
            [row] = [row for row in self.payments if row['id'] == body['payment']]
            row['status'], self.plan = 'paid', row['plan']
            return httpx.Response(200, json=True)
        assert place == '/rest/v1/payments'
        if request.method == 'POST':
            self.payments.append({**body, 'id': f'p{len(self.payments)}', 'status': 'pending'})
            return httpx.Response(201)
        asked = request.url.params
        assert asked['owner_id'] == 'eq.' + STUDENT and asked['status'] == 'eq.pending' and asked['is_test'] == 'is.true'
        return httpx.Response(200, json=[row for row in reversed(self.payments) if row['status'] == 'pending'])

    def safepay(self, request, body):
        if request.url.path == '/order/payments/v3/':
            token = f'track_{len(self.trackers)}'
            self.trackers[token] = dict(token=token, state='TRACKER_STARTED', purchase_totals=dict(
                quote_amount=dict(currency=body['currency'], amount=body['amount'])))
            return httpx.Response(201, json=dict(data=dict(tracker=self.trackers[token])))
        if request.url.path == '/client/passport/v1/token':
            return httpx.Response(200, json=dict(data='pass=='))
        return httpx.Response(200, json=dict(data=dict(tracker=self.trackers[request.url.path.rsplit('/', 1)[-1]])))


@pytest.fixture
def world(authorized, monkeypatch):
    world = World()
    async def student(token):
        return STUDENT
    monkeypatch.setattr(main, 'verify', student)
    monkeypatch.setattr(main, 'read_plan', read_plan)
    monkeypatch.setattr(main.shared, 'http', httpx.AsyncClient(transport=httpx.MockTransport(world)))
    monkeypatch.setattr(main, 'SAFEPAY', payments.Safepay('sandbox', 'sec_test', 'safepay-secret'))
    monkeypatch.setattr(main, 'ACCOUNT_KEY', 'sb_secret_test')
    monkeypatch.setattr(main, 'RATE', 1000)
    monkeypatch.setitem(fixtures, 'Report', report)
    return world


def ask():
    return client.post(base+'chat', headers=headers, json={'message': 'Help'})


def pay(action, **body):
    return client.post('/api/v1/payments/'+action, headers=headers, json=body)


def buy(plan='plus', months=1, target='web'):
    return pay('checkout', plan=plan, months=months, target=target)


# --- Limits of a plan -------------------------------------------------------

def test_each_kind_has_its_own_limit(world):
    assert [ask().status_code for _ in range(3)] == [200, 200, 402]
    assert 'AI Tutor' in ask().json()['detail']
    assert client.post(base+'study-plan', headers=headers, json=plan).status_code == 200
    assert client.post(base+'study-plan', headers=headers, json=plan).status_code == 402
    topic = dict(**course, mode='notes', topic='ATP')
    assert client.post(path, headers=headers, data=topic).status_code == 200
    assert client.post(path, headers=headers, data=topic).status_code == 402
    assert world.usage == dict(tutor=2, study_plans=1, materials=1)
    world.plan = 'plus'
    assert ask().status_code == 200


def test_a_failed_answer_is_not_counted(world, monkeypatch):
    async def broken(*args, **kwargs):
        raise RuntimeError()
    good = main.genai.models.AsyncModels.generate_content
    monkeypatch.setattr(main.genai.models.AsyncModels, 'generate_content', broken)
    assert ask().status_code == 502
    assert client.post(path, headers=headers, data=dict(**course, mode='mcq', questionCount=99, topic='ATP')).status_code == 422
    assert world.usage == {} and not main.spending
    monkeypatch.setattr(main.genai.models.AsyncModels, 'generate_content', good)
    assert ask().status_code == 200


def test_the_last_answer_cannot_be_used_twice_at_once(world, monkeypatch):
    world.usage['tutor'] = 1
    waiting, release = threading.Semaphore(0), threading.Event()
    async def slow(*args, **kwargs):
        waiting.release()
        while not release.is_set():
            await main.asyncio.sleep(.01)
        return type('Response', (), {'text': json.dumps(fixtures['Reply'])})
    monkeypatch.setattr(main.genai.models.AsyncModels, 'generate_content', slow)
    results = []
    first = threading.Thread(target=lambda: results.append(ask().status_code))
    first.start()
    assert waiting.acquire(timeout=5)
    second = ask()
    release.set()
    first.join(5)
    assert results == [200] and second.status_code == 402
    assert world.usage == dict(tutor=2) and not main.spending


def test_pages_and_questions(world):
    writer = PdfWriter()
    for _ in range(2):
        writer.append(PdfReader(io.BytesIO(pdf())))
    out = io.BytesIO()
    writer.write(out)
    def send(**fields):
        return client.post(path, headers=headers, data=dict(**course, **fields), files={'file': ('a.pdf', out.getvalue(), 'application/pdf')})
    blocked = send(mode='summary')
    assert blocked.status_code == 402 and 'pages' in blocked.json()['detail']
    quiz = client.post(path, headers=headers, data=dict(**course, mode='mcq', questionCount=11, topic='ATP'))
    assert quiz.status_code == 402 and 'questions' in quiz.json()['detail']
    assert world.usage == {}
    world.plan = 'plus'
    assert send(mode='summary').status_code == 200


def test_weekly_report_belongs_to_pro(world):
    def send():
        return client.post(base+'weekly-report', headers=headers, json=week)
    assert send().status_code == 402 and 'Pro' in send().json()['detail']
    world.plan = 'pro'
    assert send().json() == report
    again = send()
    assert again.status_code == 402 and 'this month' in again.json()['detail']
    assert client.post(base+'weekly-report', headers=headers, json={**week, 'quizzes': [dict(course='x', title='x', score=101)]}).status_code == 422


def test_without_plans_everything_stays_as_it_was(world):
    world.has_plans = False
    assert [ask().status_code for _ in range(5)] == [200]*5
    assert client.post(path, headers=headers, data=dict(**course, mode='notes', topic='ATP')).status_code == 200
    assert ('POST', 'count_ai_use') not in world.calls
    assert buy().status_code == 503


def test_unreachable_plans(world):
    world.down = {'my_plan'}
    assert ask().status_code == 503
    # An answer that is made reaches the student, even if it could not be counted.
    world.down = {'count_ai_use'}
    assert ask().status_code == 200
    assert world.calls.count(('POST', 'count_ai_use')) == 2


# --- Payments ---------------------------------------------------------------

def test_paying_starts_the_plan(world):
    assert pay('info').json() == dict(available=True, test=True)
    opened = buy('plus', 5)
    assert opened.status_code == 200, opened.text
    page = httpx.URL(opened.json()['url'])
    assert (page.host, page.path) == ('sandbox.api.getsafepay.com', '/embedded/')
    assert page.params['tracker'] == 'track_0' and page.params['tbt'] == 'pass==' and page.params['environment'] == 'sandbox'
    assert page.params['redirect_url'] == 'http://testserver/api/v1/payments/return/web/done'
    assert world.trackers['track_0']['purchase_totals']['quote_amount'] == dict(currency='PKR', amount=119900)
    [row] = world.payments
    assert (row['owner_id'], row['plan'], row['months'], row['amount'], row['is_test']) == (STUDENT, 'plus', 5, 1199, True)
    assert 'secret' not in opened.text and 'sec_test' not in opened.text
    # Coming back is no proof. Only Safepay's answer starts the plan.
    assert pay('confirm').json() == {'plan': None} and world.plan == 'free'
    world.trackers['track_0']['state'] = 'TRACKER_ENDED'
    assert pay('confirm').json() == {'plan': 'plus'} and world.plan == 'plus'
    assert pay('confirm').json() == {'plan': None}
    assert world.calls.count(('POST', 'activate_payment')) == 1


@pytest.mark.parametrize('change', [dict(state='TRACKER_CANCELLED'), dict(state='TRACKER_REFUNDED'), dict(token='track_9'),
    dict(purchase_totals=dict(quote_amount=dict(currency='PKR', amount=100))),
    dict(purchase_totals=dict(quote_amount=dict(currency='USD', amount=29900))), dict(purchase_totals=None)])
def test_only_a_full_payment_counts(world, change):
    buy()
    world.trackers['track_0'].update(state='TRACKER_ENDED')
    world.trackers['track_0'].update(change)
    assert pay('confirm').json() == {'plan': None} and world.plan == 'free'


def test_nobody_pays_twice_for_one_plan(world):
    buy()
    world.trackers['track_0']['state'] = 'TRACKER_ENDED'
    again = buy()
    assert again.status_code == 409 and 'arrived' in again.json()['detail']
    assert world.plan == 'plus' and len(world.trackers) == 1
    # Now it is a wish for another month.
    assert buy().status_code == 200


def test_a_smaller_plan_has_to_wait(world):
    world.plan = 'pro'
    assert buy('plus').status_code == 409
    assert buy('pro').status_code == 200


def test_wrong_orders(world):
    for order in [dict(plan='free'), dict(months=2), dict(target='https://evil.example'), dict(amount=1)]:
        assert pay('checkout', **{**dict(plan='plus', months=1, target='web'), **order}).status_code == 422
    assert not world.trackers
    for action in ['info', 'checkout', 'confirm']:
        assert client.post('/api/v1/payments/'+action, json={}).status_code == 401


def test_safepay_and_database_failures(world, monkeypatch):
    lines = []
    monkeypatch.setattr(main.log, 'log', lambda level, line: lines.append(line))
    world.down = {'/client/passport/v1/token'}
    assert buy().status_code == 502 and not world.payments
    world.down = {'/rest/v1/payments'}
    assert buy().status_code == 502 and pay('confirm').status_code == 502
    written = ''.join(lines)
    assert 'payment failure' in written and 'secret' not in written and STUDENT not in written


def test_payments_switched_off(world, monkeypatch):
    monkeypatch.setattr(main, 'SAFEPAY', None)
    assert pay('info').json() == dict(available=False, test=False)
    assert buy().status_code == 503 and pay('confirm').json() == {'plan': None}


def test_paying_and_ai_do_not_block_each_other(world, monkeypatch):
    monkeypatch.setattr(main, 'capacity', main.asyncio.Semaphore(0))
    assert ask().status_code == 429 and pay('info').status_code == 200
    monkeypatch.setattr(main, 'RATE', 1)
    assert pay('info').status_code == 429


def test_way_back(monkeypatch):
    def back(place):
        return client.get('/api/v1/payments/return/'+place, follow_redirects=False)
    monkeypatch.setattr(main, 'ORIGINS', ['https://app.example.com'])
    assert back('web/done').headers['location'] == 'https://app.example.com/#/plans?payment=done'
    page = back('app/cancelled')
    assert 'com.unimateai.app://payment/cancelled' in page.text
    assert "default-src 'none'" in page.headers['content-security-policy'] and 'script' not in page.text
    for place in ['web/x', 'evil/done']:
        assert back(place).status_code == 422
    assert client.post('/api/v1/payments/return/web/done').status_code == 401


def test_payment_settings():
    keys = dict(environment='sandbox', api_key='a', secret='b', account_key='c', public_url='', production=False)
    assert payments.read_safepay(**{**keys, 'api_key': '', 'secret': '', 'account_key': ''}) is None
    assert payments.read_safepay(**keys).is_test
    live = {**keys, 'environment': 'production', 'production': True, 'public_url': 'https://api.example.com'}
    assert not payments.read_safepay(**live).is_test
    for wrong in [{**keys, 'secret': ''}, {**keys, 'account_key': ''}, {**keys, 'environment': 'test'},
                  {**keys, 'account_key': 'sb_publishable_x'}, {**live, 'environment': 'sandbox'}, {**live, 'public_url': ''}]:
        with pytest.raises(RuntimeError) as error:
            payments.read_safepay(**wrong)
        assert not re.search(r'sb_publishable_x', str(error.value))
