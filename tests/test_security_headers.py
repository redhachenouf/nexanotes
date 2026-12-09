import pytest


@pytest.mark.parametrize(("path", "status"), [
    ("/health", 200),
    ("/notes", 200),
    ("/", 404),
    ("/sitemap.xml", 404),
])
def test_security_headers(client, path, status):
    response = client.get(path)
    assert response.status_code == status

    headers = response.headers
    csp = {rule.strip() for rule in headers["Content-Security-Policy"].split(";")}
    assert {"default-src 'none'", "frame-ancestors 'none'", "base-uri 'none'", "form-action 'none'"} <= csp
    assert headers["X-Frame-Options"] == "DENY"
    assert headers["X-Content-Type-Options"] == "nosniff"
    assert headers["Permissions-Policy"] == "camera=(), microphone=(), geolocation=()"
    assert response.cache_control.no_store
