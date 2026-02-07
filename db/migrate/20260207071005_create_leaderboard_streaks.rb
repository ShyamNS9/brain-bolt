# Per doc spec: leaderboard_streak (userId, maxStreak, updatedAt)
class CreateLeaderboardStreaks < ActiveRecord::Migration[7.2]
  def change
    create_table :leaderboard_streaks do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.integer :max_streak, null: false, default: 0

      t.timestamps
    end

    add_index :leaderboard_streaks, [:max_streak, :id], order: { max_streak: :desc }
  end
end
