import uuid

from pydantic import BaseModel


class TierInfo(BaseModel):
    name: str
    min_points: int
    # null once the player is in the top tier
    next_name: str | None
    next_min_points: int | None


class LeaderboardEntry(BaseModel):
    rank: int
    user_id: uuid.UUID
    username: str
    avatar_url: str | None
    points: int  # on this board (mode + period)
    tier: str  # from all-time points across every mode


class LeaderboardPublic(BaseModel):
    mode: str
    period: str
    total_players: int
    entries: list[LeaderboardEntry]
    # the requesting player's own standing — null rank if they haven't
    # scored on this board yet
    my_rank: int | None
    my_points: int
    my_tier: str
