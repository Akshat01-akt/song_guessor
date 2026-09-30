"""add matches

Revision ID: e1f2a3b4c5d6
Revises: d4e5f6a7b8c9
Create Date: 2026-09-29 12:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision: str = 'e1f2a3b4c5d6'
down_revision: Union[str, None] = 'd4e5f6a7b8c9'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table('matches',
    sa.Column('id', sa.UUID(), nullable=False),
    sa.Column('room_code', sa.String(length=6), nullable=False),
    sa.Column('kind', sa.Enum('quick', 'private', name='match_kind'), nullable=False),
    sa.Column('quiz_id', sa.UUID(), nullable=False),
    sa.Column('status', sa.Enum('in_progress', 'finished', 'abandoned', name='match_status'), server_default='in_progress', nullable=False),
    sa.Column('started_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.Column('finished_at', sa.DateTime(timezone=True), nullable=True),
    sa.ForeignKeyConstraint(['quiz_id'], ['quizzes.id'], ),
    sa.PrimaryKeyConstraint('id')
    )
    op.create_index('ix_matches_quiz_id', 'matches', ['quiz_id'])
    op.create_table('match_players',
    sa.Column('id', sa.UUID(), nullable=False),
    sa.Column('match_id', sa.UUID(), nullable=False),
    sa.Column('user_id', sa.UUID(), nullable=False),
    sa.Column('session_id', sa.UUID(), nullable=False),
    sa.Column('score', sa.Integer(), server_default='0', nullable=False),
    sa.Column('placement', sa.Integer(), nullable=True),
    sa.Column('result', sa.Enum('win', 'loss', 'draw', name='match_result'), nullable=True),
    sa.Column('left_early', sa.Boolean(), server_default='false', nullable=False),
    sa.ForeignKeyConstraint(['match_id'], ['matches.id'], ),
    sa.ForeignKeyConstraint(['session_id'], ['quiz_sessions.id'], ),
    sa.ForeignKeyConstraint(['user_id'], ['users.id'], ),
    sa.PrimaryKeyConstraint('id'),
    sa.UniqueConstraint('session_id')
    )
    op.create_index('ix_match_players_match_id', 'match_players', ['match_id'])
    op.create_index('ix_match_players_user_id', 'match_players', ['user_id'])


def downgrade() -> None:
    op.drop_table('match_players')
    op.drop_table('matches')
    sa.Enum(name='match_result').drop(op.get_bind())
    sa.Enum(name='match_status').drop(op.get_bind())
    sa.Enum(name='match_kind').drop(op.get_bind())
