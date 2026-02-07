# Per doc spec: user_state (userId, currentDifficulty, streak, maxStreak,
#               totalScore, lastQuestionId, lastAnswerAt, stateVersion)
# Our additions: question_served_at, lock_version
class CreateUserStates < ActiveRecord::Migration[7.2]
  def change
    create_table :user_states do |t|
      t.references :user,              null: false, foreign_key: true, index: { unique: true }
      t.integer    :current_difficulty, null: false, default: 2
      t.integer    :streak,            null: false, default: 0
      t.integer    :max_streak,        null: false, default: 0
      t.decimal    :total_score,       null: false, default: 0, precision: 12, scale: 2
      t.bigint     :last_question_id                                # FK to questions
      t.datetime   :last_answer_at                                  # per doc spec
      t.datetime   :question_served_at                              # our addition: for response time
      t.integer    :state_version,     null: false, default: 0      # per doc spec (optimistic concurrency)

      t.timestamps
    end

    add_foreign_key :user_states, :questions, column: :last_question_id
  end
end
