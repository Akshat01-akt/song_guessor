"""add daily challenges

Revision ID: d4e5f6a7b8c9
Revises: c7d2e8f9a1b3
Create Date: 2026-09-24 17:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision: str = 'd4e5f6a7b8c9'
down_revision: Union[str, None] = 'c7d2e8f9a1b3'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute("ALTER TYPE quiz_source_type ADD VALUE IF NOT EXISTS 'daily'")
    op.create_table('daily_challenges',
    sa.Column('id', sa.UUID(), nullable=False),
    sa.Column('challenge_date', sa.Date(), nullable=False),
    sa.Column('quiz_id', sa.UUID(), nullable=False),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.ForeignKeyConstraint(['quiz_id'], ['quizzes.id'], ),
    sa.PrimaryKeyConstraint('id'),
    sa.UniqueConstraint('challenge_date'),
    sa.UniqueConstraint('quiz_id')
    )


def downgrade() -> None:
    op.drop_table('daily_challenges')
    # Postgres can't drop a single enum value; 'daily' stays on quiz_source_type.
