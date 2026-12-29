process.env.NODE_ENV = 'test'
process.env.DATABASE_URL = 'postgres://holloww:holloww@127.0.0.1:5433/holloww_test'
process.env.AUTH_SECRET = 'test-secret-that-is-at-least-32-chars-long'
process.env.PUBLIC_URL = 'http://localhost:8787'
delete process.env.RESEND_API_KEY
delete process.env.SOURCE_RELAY_URL
delete process.env.SOURCE_RELAY_TOKEN
delete process.env.EMAIL_FROM
