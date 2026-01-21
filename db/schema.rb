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

ActiveRecord::Schema[8.1].define(version: 2026_01_21_022134) do
  create_table "playlists", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "last_played_at"
    t.string "thumbnail_url"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.integer "videos_count", default: 0
    t.string "youtube_playlist_id", null: false
    t.index ["youtube_playlist_id"], name: "index_playlists_on_youtube_playlist_id", unique: true
  end

  create_table "videos", force: :cascade do |t|
    t.string "album"
    t.boolean "album_overridden", default: false, null: false
    t.string "artist"
    t.boolean "artist_overridden", default: false, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "director"
    t.boolean "director_overridden", default: false, null: false
    t.integer "duration_seconds"
    t.integer "playlist_id", null: false
    t.integer "position", null: false
    t.string "processed_path"
    t.string "thumbnail_url"
    t.string "title", null: false
    t.boolean "title_overridden", default: false, null: false
    t.datetime "updated_at", null: false
    t.string "youtube_video_id", null: false
    t.index ["playlist_id", "position"], name: "index_videos_on_playlist_id_and_position"
    t.index ["playlist_id"], name: "index_videos_on_playlist_id"
  end

  add_foreign_key "videos", "playlists"
end
