"""Safepay: opens a payment page and asks whether it was paid.

The app never says that a payment worked. Only the answer of Safepay counts.
Written after https://safepay-docs.netlify.app/build-your-integration/express-checkout
"""
from urllib.parse import quote, urlencode

SERVERS = {'sandbox': 'https://sandbox.api.getsafepay.com', 'production': 'https://api.getsafepay.com'}
PAGES = {'sandbox': 'https://sandbox.api.getsafepay.com/embedded/', 'production': 'https://getsafepay.com/embedded/'}
CURRENCY = 'PKR'


class Safepay:
    def __init__(self, environment, api_key, secret):
        self.environment = environment
        self.api_key = api_key
        self._headers = {'X-SFPY-MERCHANT-SECRET': secret}

    @property
    def is_test(self):
        return self.environment != 'production'

    async def _ask(self, http, method, path, body=None):
        response = await http.request(method, SERVERS[self.environment] + path, json=body,
                                      headers=self._headers, timeout=20)
        response.raise_for_status()
        return response.json()['data']

    async def open(self, http, rupees, done, cancelled):
        """A new payment: its tracker, and the page on which the student pays."""
        data = await self._ask(http, 'POST', '/order/payments/v3/', {
            'merchant_api_key': self.api_key,
            'intent': 'CYBERSOURCE',
            'mode': 'payment',
            'entry_mode': 'raw',
            'currency': CURRENCY,
            'amount': rupees * 100,  # in paisa
            'metadata': {'source': 'hosted'},
        })
        tracker = data['tracker']['token']
        page = await self._ask(http, 'POST', '/client/passport/v1/token')
        if not isinstance(tracker, str) or not tracker or not isinstance(page, str) or not page:
            raise ValueError('unexpected answer')
        return tracker, PAGES[self.environment] + '?' + urlencode({
            'environment': self.environment,
            'tracker': tracker,
            'tbt': page,
            'source': 'hosted',
            'redirect_url': done,
            'cancel_url': cancelled,
        })

    async def is_paid(self, http, tracker, rupees):
        """Whether this payment was made in full."""
        data = await self._ask(http, 'GET', '/reporter/api/v1/payments/' + quote(tracker, safe=''))
        # The two pages of the documentation show the tracker at different depths.
        found = data['tracker'] if isinstance(data.get('tracker'), dict) else data
        price = (found.get('purchase_totals') or {}).get('quote_amount') or {}
        return (found.get('token') == tracker and found.get('state') == 'TRACKER_ENDED'
                and price.get('currency') == CURRENCY and price.get('amount') == rupees * 100)


def read_safepay(environment, api_key, secret, account_key, public_url, production):
    """The payment settings, or None when payments are not set up."""
    if not (api_key or secret or account_key):
        return None
    if not (api_key and secret and account_key):
        raise RuntimeError('Set SAFEPAY_API_KEY, SAFEPAY_SECRET_KEY and SUPABASE_SECRET_KEY together.')
    if environment not in SERVERS:
        raise RuntimeError('SAFEPAY_ENVIRONMENT must be sandbox or production.')
    if account_key.startswith('sb_publishable_'):
        raise RuntimeError('SUPABASE_SECRET_KEY holds the publishable key. Use the secret key.')
    if production and environment != 'production':
        # Anyone could start a plan with a test card.
        raise RuntimeError('SAFEPAY_ENVIRONMENT must be production when APP_ENV is production.')
    if production and not public_url.startswith('https://'):
        raise RuntimeError('Set PUBLIC_URL to the https address of this server.')
    return Safepay(environment, api_key, secret)
