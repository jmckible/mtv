class CreateVideos < ActiveRecord::Migration[8.1]
  def change
    create_table :videos do |t|
      t.references :playlist, null: false, foreign_key: true
      t.string :title, null: false
      t.string :artist
      t.string :youtube_video_id, null: false
      t.string :thumbnail_url
      t.integer :position, null: false
      t.integer :duration_seconds

      t.timestamps
    end

    add_index :videos, [:playlist_id, :position]
  end
end
