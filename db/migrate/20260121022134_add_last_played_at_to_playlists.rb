class AddLastPlayedAtToPlaylists < ActiveRecord::Migration[8.1]
  def change
    add_column :playlists, :last_played_at, :datetime
  end
end
