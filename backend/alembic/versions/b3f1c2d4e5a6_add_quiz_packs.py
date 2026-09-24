"""add quiz packs

Revision ID: b3f1c2d4e5a6
Revises: 8c77371ec6a4
Create Date: 2026-09-24 13:00:00.000000

"""
import uuid
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = 'b3f1c2d4e5a6'
down_revision: Union[str, None] = '8c77371ec6a4'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

# (title, search_terms, difficulty, icon, accent_color)
_SEED_PACKS = [
    ("90s Hits", ["90s hits"], "medium", "retro", "#FF6FB5"),
    ("2000s Throwbacks", ["2000s hits"], "medium", "star", "#4DA6FF"),
    ("Bollywood Classics", ["bollywood"], "medium", "movie", "#FFB84D"),
    ("Rock Legends", ["classic rock"], "hard", "guitar", "#FF5252"),
    ("Hip-Hop Heat", ["hip hop hits"], "medium", "mic", "#B388FF"),
    ("Love Songs", ["love songs"], "easy", "heart", "#FF8FA3"),
    ("Dance Floor", ["dance hits"], "medium", "dance", "#1ED760"),
    ("Country Roads", ["country hits"], "easy", "country", "#C8A26B"),
]


def upgrade() -> None:
    quiz_packs = op.create_table('quiz_packs',
    sa.Column('id', sa.UUID(), nullable=False),
    sa.Column('title', sa.String(length=64), nullable=False),
    sa.Column('search_terms', postgresql.JSONB(astext_type=sa.Text()), nullable=False),
    sa.Column('difficulty', postgresql.ENUM(name='quiz_difficulty', create_type=False), nullable=False),
    sa.Column('question_count', sa.Integer(), nullable=False),
    sa.Column('icon', sa.String(length=32), nullable=False),
    sa.Column('accent_color', sa.String(length=7), nullable=False),
    sa.Column('sort_order', sa.Integer(), nullable=False),
    sa.Column('is_active', sa.Boolean(), nullable=False),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.PrimaryKeyConstraint('id')
    )
    op.bulk_insert(
        quiz_packs,
        [
            {
                "id": uuid.uuid4(),
                "title": title,
                "search_terms": terms,
                "difficulty": difficulty,
                "question_count": 10,
                "icon": icon,
                "accent_color": color,
                "sort_order": i,
                "is_active": True,
            }
            for i, (title, terms, difficulty, icon, color) in enumerate(_SEED_PACKS)
        ],
    )

    op.execute("ALTER TYPE quiz_source_type ADD VALUE IF NOT EXISTS 'pack'")
    op.add_column('quizzes', sa.Column('pack_id', sa.UUID(), nullable=True))
    op.create_foreign_key('quizzes_pack_id_fkey', 'quizzes', 'quiz_packs', ['pack_id'], ['id'])


def downgrade() -> None:
    op.drop_constraint('quizzes_pack_id_fkey', 'quizzes', type_='foreignkey')
    op.drop_column('quizzes', 'pack_id')
    op.drop_table('quiz_packs')
    # Postgres can't drop a single enum value; 'pack' stays on quiz_source_type.
