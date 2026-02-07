# Per doc spec: answer_log (id, userId, questionId, difficulty, answer,
#               correct, scoreDelta, streakAtAnswer, answeredAt)
# Our additions: idempotency_key, response_time_ms, flagged, streak_multiplier, quiz_session_id
class CreateAnswerLogs < ActiveRecord::Migration[7.2]
  def change
    create_table :answer_logs do |t|
      t.references :user,         null: false, foreign_key: true
      t.references :quiz_session, null: false, foreign_key: true    # our addition
      t.references :question,     null: false, foreign_key: true
      t.integer    :difficulty,          null: false                 # difficulty at time of answer
      t.string     :answer,              null: false                 # selected answer
      t.boolean    :correct,             null: false
      t.decimal    :score_delta,         null: false, default: 0, precision: 10, scale: 2
      t.integer    :streak_at_answer,    null: false, default: 0
      t.decimal    :streak_multiplier,   null: false, default: 1.0, precision: 4, scale: 2  # our addition
      t.string     :idempotency_key,     null: false                # our addition: prevents double-scoring
      t.integer    :response_time_ms                                # our addition: anti-abuse tracking
      t.boolean    :flagged,             null: false, default: false # our addition: abuse flag
      t.datetime   :answered_at,         null: false

      t.timestamps
    end

    add_index :answer_logs, :idempotency_key, unique: true
    add_index :answer_logs, [:user_id, :question_id]
    add_index :answer_logs, [:user_id, :flagged]
  end
end
