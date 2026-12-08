import os
from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker

load_dotenv()

# ── MySQL: root / root / localhost:3306 / yk_academy ──────────────────────────
SQLALCHEMY_DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "mysql+pymysql://root:root@localhost:3306/yk_academy2"
)

engine = create_engine(
    SQLALCHEMY_DATABASE_URL,
    pool_pre_ping=True,   # auto-reconnect on dropped connections
    pool_recycle=3600,    # recycle connections every hour
    pool_size=10,
    max_overflow=20,
    echo=False,           # set True to print SQL queries in terminal
)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
