# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_02_07_071005) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "answer_logs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "quiz_session_id", null: false
    t.bigint "question_id", null: false
    t.integer "difficulty", null: false
    t.string "answer", null: false
    t.boolean "correct", null: false
    t.decimal "score_delta", precision: 10, scale: 2, default: "0.0", null: false
    t.integer "streak_at_answer", default: 0, null: false
    t.decimal "streak_multiplier", precision: 4, scale: 2, default: "1.0", null: false
    t.string "idempotency_key", null: false
    t.integer "response_time_ms"
    t.boolean "flagged", default: false, null: false
    t.datetime "answered_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["idempotency_key"], name: "index_answer_logs_on_idempotency_key", unique: true
    t.index ["question_id"], name: "index_answer_logs_on_question_id"
    t.index ["quiz_session_id"], name: "index_answer_logs_on_quiz_session_id"
    t.index ["user_id", "flagged"], name: "index_answer_logs_on_user_id_and_flagged"
    t.index ["user_id", "question_id"], name: "index_answer_logs_on_user_id_and_question_id"
    t.index ["user_id"], name: "index_answer_logs_on_user_id"
  end

  create_table "leaderboard_scores", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.decimal "total_score", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["total_score", "id"], name: "index_leaderboard_scores_on_total_score_and_id", order: { total_score: :desc }
    t.index ["user_id"], name: "index_leaderboard_scores_on_user_id", unique: true
  end

  create_table "leaderboard_streaks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "max_streak", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["max_streak", "id"], name: "index_leaderboard_streaks_on_max_streak_and_id", order: { max_streak: :desc }
    t.index ["user_id"], name: "index_leaderboard_streaks_on_user_id", unique: true
  end

  create_table "questions", force: :cascade do |t|
    t.integer "difficulty", null: false
    t.text "prompt", null: false
    t.jsonb "choices", null: false
    t.string "correct_answer", null: false
    t.string "correct_answer_hash", null: false
    t.jsonb "tags", default: []
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["difficulty", "id"], name: "index_questions_on_difficulty_and_id"
    t.index ["difficulty"], name: "index_questions_on_difficulty"
  end

  create_table "quiz_sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.decimal "session_score", precision: 12, scale: 2, default: "0.0", null: false
    t.integer "questions_answered", default: 0, null: false
    t.integer "correct_answers", default: 0, null: false
    t.integer "max_streak", default: 0, null: false
    t.integer "max_difficulty", default: 1, null: false
    t.datetime "last_activity_at"
    t.datetime "ended_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "created_at"], name: "index_quiz_sessions_on_user_id_and_created_at"
    t.index ["user_id", "ended_at"], name: "index_quiz_sessions_on_user_id_and_ended_at"
    t.index ["user_id"], name: "index_quiz_sessions_on_user_id"
  end

  create_table "user_states", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "current_difficulty", default: 2, null: false
    t.integer "streak", default: 0, null: false
    t.integer "max_streak", default: 0, null: false
    t.decimal "total_score", precision: 12, scale: 2, default: "0.0", null: false
    t.bigint "last_question_id"
    t.datetime "last_answer_at"
    t.datetime "question_served_at"
    t.integer "state_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_user_states_on_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "username", null: false
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  add_foreign_key "answer_logs", "questions"
  add_foreign_key "answer_logs", "quiz_sessions"
  add_foreign_key "answer_logs", "users"
  add_foreign_key "leaderboard_scores", "users"
  add_foreign_key "leaderboard_streaks", "users"
  add_foreign_key "quiz_sessions", "users"
  add_foreign_key "user_states", "questions", column: "last_question_id"
  add_foreign_key "user_states", "users"
end
