def test_health_reports_which_services_are_configured(client):
    body = client.get("/health").json()
    assert body["status"] == "ok"
    assert body["services"] == {"classification": False, "consultation": False}
    assert client.get("/").json() == body
