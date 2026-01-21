class Playlist::VideosController < ApplicationController
  def show
    @playlist = Playlist.find(params[:playlist_id])
    @video = @playlist.videos.find_by!(position: params[:position])
    @playlist.touch(:last_played_at)
    render 'playlists/play', layout: 'player'
  end
end
