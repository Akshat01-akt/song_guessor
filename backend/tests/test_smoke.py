from tests.helpers import auth, make_user


def test_health(client):
    assert client.get("/api/v1/health").json()["status"] == "ok"


def test_authenticated_request(client, run, db_clean):
    _, token = run(make_user, "smoke")
    assert client.get("/api/v1/users/me", headers=auth(token)).json()["username"] == "smoke"
