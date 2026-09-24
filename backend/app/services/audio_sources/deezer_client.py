"""Deezer public API — used only for genre listing and playlist import.
Deezer's track-level discovery endpoints (search/track, artist/top, chart)
return empty results from some regions even with a nonzero `total`; genre
listing and direct playlist-track fetches are unaffected, so that's all we
use it for. See app/services/audio_sources/itunes_client.py for everything
track-search related."""

import re

import httpx

DEEZER_BASE_URL = "https://api.deezer.com"

_client = httpx.AsyncClient(base_url=DEEZER_BASE_URL, timeout=10.0, follow_redirects=True)

_PLAYLIST_ID_RE = re.compile(r"playlist/(\d+)")


async def list_genres() -> list[dict]:
    response = await _client.get("/genre")
    response.raise_for_status()
    return [g for g in response.json().get("data", []) if g.get("id") != 0]  # 0 = "All"


async def resolve_playlist_id(url_or_id: str) -> str:
    """Extract a Deezer playlist id from a bare id, a full playlist URL, or a
    share link that needs a redirect to resolve to the canonical URL."""
    candidate = url_or_id.strip()
    if candidate.isdigit():
        return candidate

    match = _PLAYLIST_ID_RE.search(candidate)
    if match:
        return match.group(1)

    response = await _client.get(candidate)
    match = _PLAYLIST_ID_RE.search(str(response.url))
    if match:
        return match.group(1)

    raise ValueError("Could not find a Deezer playlist ID in that link")


async def get_playlist_meta(playlist_id: str) -> dict:
    response = await _client.get(f"/playlist/{playlist_id}")
    response.raise_for_status()
    data = response.json()
    if "error" in data:
        raise ValueError(data["error"].get("message", "Deezer playlist not found"))
    return data


async def get_playlist_tracks(playlist_id: str, limit: int = 100) -> list[dict]:
    response = await _client.get(f"/playlist/{playlist_id}/tracks", params={"limit": limit})
    response.raise_for_status()
    data = response.json()
    if "error" in data:
        raise ValueError(data["error"].get("message", "Deezer playlist not found"))
    return data.get("data", [])
