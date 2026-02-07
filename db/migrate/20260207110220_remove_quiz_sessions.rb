class RemoveQuizSessions < ActiveRecord::Migration[7.2]
  def up
    # Clear data from all tables except users and questions
    execute "DELETE FROM answer_logs"
    execute "DELETE FROM leaderboard_scores"
    execute "DELETE FROM leaderboard_streaks"
    execute "DELETE FROM user_states"

    # Remove quiz_session_id FK and column from answer_logs
    remove_foreign_key :answer_logs, :quiz_sessions
    remove_index :answer_logs, :quiz_session_id
    remove_column :answer_logs, :quiz_session_id

    # Drop the quiz_sessions table
    drop_table :quiz_sessions
  end

  def down
    create_table :quiz_sessions do |t|
      t.bigint :user_id, null: false
      t.decimal :session_score, precision: 12, scale: 2, default: "0.0", null: false
      t.integer :questions_answered, default: 0, null: false
      t.integer :correct_answers, default: 0, null: false
      t.integer :max_streak, default: 0, null: false
      t.integer :max_difficulty, default: 1, null: false
      t.datetime :last_activity_at
      t.datetime :ended_at
      t.timestamps
    end

    add_index :quiz_sessions, :user_id
    add_index :quiz_sessions, [ :user_id, :ended_at ]
    add_index :quiz_sessions, [ :user_id, :created_at ]
    add_foreign_key :quiz_sessions, :users

    add_column :answer_logs, :quiz_session_id, :bigint
    add_index :answer_logs, :quiz_session_id
    add_foreign_key :answer_logs, :quiz_sessions
  end
end
