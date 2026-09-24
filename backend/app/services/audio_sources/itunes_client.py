"""iTunes Search API — no auth required, and (unlike Deezer's track-level
endpoints) works reliably regardless of the caller's region. Used for
artist search, artist top songs, and genre/random song search."""

import httpx

ITUNES_BASE_URL = "https://itunes.apple.com"

_client = httpx.AsyncClient(base_url=ITUNES_BASE_URL, timeout=10.0)


async def search_artists(term: str, limit: int = 10) -> list[dict]:
    response = await _client.get(
        "/search", params={"term": term, "entity": "musicArtist", "limit": limit}
    )
    response.raise_for_status()
    return response.json().get("results", [])


async def artist_top_songs(artist_id: str, limit: int = 25) -> list[dict]:
    # a lookup by artist id with entity=song returns the artist itself as
    # results[0], followed by their songs — over-fetch by one and filter.
    response = await _client.get(
        "/lookup", params={"id": artist_id, "entity": "song", "limit": limit + 1}
    )
    response.raise_for_status()
    results = response.json().get("results", [])
    return [r for r in results if r.get("wrapperType") == "track"][:limit]


async def search_songs(term: str, limit: int = 25) -> list[dict]:
    response = await _client.get(
        "/search",
        params={"term": term, "media": "music", "entity": "song", "limit": limit},
    )
    response.raise_for_status()
    return response.json().get("results", [])
