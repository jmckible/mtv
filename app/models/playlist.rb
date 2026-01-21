class Playlist < ApplicationRecord
  include Playlist::Importable

  has_many :videos, -> { order(:position) }, dependent: :destroy

  validates :title, presence: true
  validates :youtube_playlist_id, presence: true, uniqueness: true
end
