# Our addition on top of doc spec: per-session tracking
class CreateQuizSessions < ActiveRecord::Migration[7.2]
  def change
    create_table :quiz_sessions do |t|
      t.references :user,              null: false, foreign_key: true
      t.decimal    :session_score,     null: false, default: 0, precision: 12, scale: 2
      t.integer    :questions_answered, null: false, default: 0
      t.integer    :correct_answers,   null: false, default: 0
      t.integer    :max_streak,        null: false, default: 0      # best streak this session
      t.integer    :max_difficulty,    null: false, default: 1      # highest difficulty reached
      t.datetime   :last_activity_at
      t.datetime   :ended_at                                        # null = active session

      t.timestamps
    end

    add_index :quiz_sessions, [:user_id, :ended_at]
    add_index :quiz_sessions, [:user_id, :created_at]
  end
end
