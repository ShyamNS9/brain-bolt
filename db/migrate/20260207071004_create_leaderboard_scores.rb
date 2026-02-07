# Per doc spec: leaderboard_score (userId, totalScore, updatedAt)
class CreateLeaderboardScores < ActiveRecord::Migration[7.2]
  def change
    create_table :leaderboard_scores do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.decimal :total_score, null: false, default: 0, precision: 12, scale: 2

      t.timestamps
    end

    add_index :leaderboard_scores, [:total_score, :id], order: { total_score: :desc }
  end
end
