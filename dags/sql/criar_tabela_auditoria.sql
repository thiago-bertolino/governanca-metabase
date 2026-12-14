CREATE TABLE IF NOT EXISTS limpeza_questions_metabase (
    question_id       INTEGER PRIMARY KEY,
    question_name     TEXT,
    question_link     TEXT,
    created_date      DATE,
    last_updated_date DATE,
    last_months_total INTEGER,
    execution_total   INTEGER,
    disable_question  BOOLEAN
);
