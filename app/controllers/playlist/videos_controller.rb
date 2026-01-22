class Playlist::VideosController < ApplicationController
  def show
    @playlist = Playlist.find params[:playlist_id]
    @video = @playlist.videos.find_by! position: params[:position]
    return if !Rails.env.development? && fresh_when(@playlist)
    render 'playlists/play', layout: 'player'
  end
end
