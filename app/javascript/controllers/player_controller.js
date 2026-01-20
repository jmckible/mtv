import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["video", "nativeVideo", "chyron", "title", "artist"]
  static values = {
    videos: Array,
    returnUrl: String,
    shuffle: Boolean,
    playlistId: Number
  }

  connect() {
    this.currentIndex = 0
    if (this.shuffleValue) {
      this.videosValue = this.shuffleArray(this.videosValue)
    }
    this.player = null
    this.chyronTimeout = null
    this.endChyronTimeout = null
    this.useNativeVideo = this.isMobile()

    if (this.useNativeVideo) {
      this.element.classList.add("native-video")
      this.initNativePlayer()
    } else {
      this.loadYouTubeAPI()
    }
  }

  disconnect() {
    this.clearTimeouts()
    if (this.player) {
      this.player.destroy()
    }
  }

  isMobile() {
    const params = new URLSearchParams(window.location.search)
    if (params.has('native')) return true
    if (params.has('youtube')) return false
    return /iPhone|iPad|iPod|Android/i.test(navigator.userAgent)
  }

  // Native video player (mobile with AirPlay support)
  async initNativePlayer() {
    this.videoTarget.style.display = "none"
    this.nativeVideoTarget.style.display = "block"

    this.nativeVideoTarget.addEventListener("ended", () => this.playNext())
    this.nativeVideoTarget.addEventListener("playing", () => this.scheduleEndChyron())

    await this.loadNativeVideo()
  }

  async loadNativeVideo() {
    const video = this.currentVideo
    if (!video) return

    try {
      console.log("Fetching stream for:", video.dbId)
      const response = await fetch(`/playlists/${this.playlistIdValue}/videos/${video.dbId}/stream`)
      const data = await response.json()
      console.log("Stream response:", data)

      if (data.error) {
        console.error("Stream fetch failed:", data.error)
        alert(`Invidious failed: ${data.error}\n\nFalling back to YouTube`)
        this.fallbackToYouTube()
        return
      }

      this.nativeVideoTarget.src = data.url
      this.nativeVideoTarget.play()
      this.showChyron()
      this.requestFullscreen()
    } catch (e) {
      console.error("Stream fetch failed:", e)
      alert(`Stream fetch error: ${e.message}\n\nFalling back to YouTube`)
      this.fallbackToYouTube()
    }
  }

  fallbackToYouTube() {
    this.useNativeVideo = false
    this.element.classList.remove("native-video")
    this.nativeVideoTarget.style.display = "none"
    this.videoTarget.style.display = "block"
    this.loadYouTubeAPI()
  }

  // YouTube iframe player (desktop)
  loadYouTubeAPI() {
    if (window.YT && window.YT.Player) {
      this.initPlayer()
      return
    }

    window.onYouTubeIframeAPIReady = () => this.initPlayer()

    const script = document.createElement("script")
    script.src = "https://www.youtube.com/iframe_api"
    document.head.appendChild(script)
  }

  initPlayer() {
    const video = this.currentVideo
    if (!video) return

    this.player = new YT.Player(this.videoTarget, {
      videoId: video.id,
      playerVars: {
        autoplay: 1,
        controls: 1,
        modestbranding: 1,
        rel: 0,
        playsinline: 1,
        fs: 1
      },
      events: {
        onReady: (event) => this.onPlayerReady(event),
        onStateChange: (event) => this.onStateChange(event)
      }
    })
  }

  onPlayerReady(event) {
    this.showChyron()
    this.requestFullscreen()
  }

  onStateChange(event) {
    switch (event.data) {
      case YT.PlayerState.PLAYING:
        this.scheduleEndChyron()
        break
      case YT.PlayerState.ENDED:
        this.playNext()
        break
    }
  }

  get currentVideo() {
    return this.videosValue[this.currentIndex]
  }

  showChyron() {
    const video = this.currentVideo
    if (!video) return

    this.titleTarget.textContent = video.title
    this.artistTarget.textContent = video.artist || ""
    this.chyronTarget.classList.add("visible")
    this.updateMediaSession()

    this.clearTimeouts()
    this.chyronTimeout = setTimeout(() => {
      this.hideChyron()
    }, 5000)
  }

  updateMediaSession() {
    if (!('mediaSession' in navigator)) return

    const video = this.currentVideo
    if (!video) return

    navigator.mediaSession.metadata = new MediaMetadata({
      title: video.title,
      artist: video.artist || '',
      album: 'MTV',
      artwork: video.thumbnail ? [{ src: video.thumbnail, sizes: '512x512', type: 'image/jpeg' }] : []
    })

    navigator.mediaSession.setActionHandler('nexttrack', () => this.playNext())
  }

  hideChyron() {
    this.chyronTarget.classList.remove("visible")
  }

  scheduleEndChyron() {
    const video = this.currentVideo
    if (!video || !video.duration) return

    this.clearTimeouts()

    const showTime = (video.duration - 10) * 1000
    if (showTime > 0) {
      this.endChyronTimeout = setTimeout(() => {
        this.showChyron()
      }, showTime)
    }
  }

  clearTimeouts() {
    if (this.chyronTimeout) {
      clearTimeout(this.chyronTimeout)
      this.chyronTimeout = null
    }
    if (this.endChyronTimeout) {
      clearTimeout(this.endChyronTimeout)
      this.endChyronTimeout = null
    }
  }

  async playNext() {
    this.currentIndex++

    if (this.currentIndex >= this.videosValue.length) {
      this.exitPlayer()
      return
    }

    if (this.useNativeVideo) {
      await this.loadNativeVideo()
    } else {
      const video = this.currentVideo
      this.player.loadVideoById(video.id)
      this.showChyron()
    }
  }

  exitPlayer() {
    this.exitFullscreen()
    window.location.href = this.returnUrlValue
  }

  exit() {
    this.exitPlayer()
  }

  requestFullscreen() {
    const elem = this.element
    if (elem.requestFullscreen) {
      elem.requestFullscreen().catch(() => {})
    } else if (elem.webkitRequestFullscreen) {
      elem.webkitRequestFullscreen()
    }
    this.lockLandscape()
  }

  exitFullscreen() {
    this.unlockOrientation()
    if (document.fullscreenElement) {
      document.exitFullscreen().catch(() => {})
    } else if (document.webkitFullscreenElement) {
      document.webkitExitFullscreen()
    }
  }

  lockLandscape() {
    if (screen.orientation && screen.orientation.lock) {
      screen.orientation.lock('landscape').catch(() => {})
    }
  }

  unlockOrientation() {
    if (screen.orientation && screen.orientation.unlock) {
      screen.orientation.unlock()
    }
  }

  shuffleArray(array) {
    const shuffled = [...array]
    for (let i = shuffled.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1))
      ;[shuffled[i], shuffled[j]] = [shuffled[j], shuffled[i]]
    }
    return shuffled
  }
}
