"""add quiz game mode

Revision ID: c7d2e8f9a1b3
Revises: b3f1c2d4e5a6
Create Date: 2026-09-24 15:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = 'c7d2e8f9a1b3'
down_revision: Union[str, None] = 'b3f1c2d4e5a6'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

game_mode = postgresql.ENUM(
    'classic', 'speed', 'progressive', 'artist_guess', 'album_guess', 'streak', 'lives',
    name='game_mode',
)


def upgrade() -> None:
    game_mode.create(op.get_bind())
    op.add_column(
        'quizzes',
        sa.Column('game_mode', game_mode, server_default='classic', nullable=False),
    )


def downgrade() -> None:
    op.drop_column('quizzes', 'game_mode')
    game_mode.drop(op.get_bind())
