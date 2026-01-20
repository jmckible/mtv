class CreatePlaylists < ActiveRecord::Migration[8.1]
  def change
    create_table :playlists do |t|
      t.string :title, null: false
      t.string :youtube_playlist_id, null: false, index: { unique: true }
      t.string :thumbnail_url
      t.integer :videos_count, default: 0

      t.timestamps
    end
  end
end
