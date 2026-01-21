import { Controller } from '@hotwired/stimulus'
import { patch } from '@rails/request.js'

export default class extends Controller {
  static targets = ['video', 'nativeVideo', 'chyron', 'title', 'artist', 'album', 'loading', 'loadingText',
    'controls', 'playPause', 'progressFill', 'progressSlider', 'timeDisplay', 'airplayBtn']
  static values = {
    videos: Array,
    returnUrl: String,
    shuffle: Boolean,
    playlistId: Number,
    startIndex: Number,
    baseUrl: String
  }

  connect() {
    if (this.shuffleValue) {
      this.videosValue = this.shuffleArray(this.videosValue)
      this.currentIndex = this.videosValue.findIndex(
        (v) => v.position === this.startIndexValue
      )
      if (this.currentIndex < 0) this.currentIndex = 0
    } else {
      this.currentIndex = this.startIndexValue || 0
    }

    this.updateUrl()
    this.player = null
    this.chyronTimeout = null
    this.endChyronTimeout = null
    this.controlsHideTimeout = null
    this.isSeeking = false
    this.useNativeVideo = this.isMobile()

    if (this.useNativeVideo) {
      this.element.classList.add('native-video')
      this.initNativePlayer()
    } else {
      this.loadYouTubeAPI()
    }
  }

  disconnect() {
    this.clearTimeouts()
    this.clearControlsTimeout()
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
    this.videoTarget.style.display = 'none'
    this.nativeVideoTarget.style.display = 'block'

    // Video event listeners
    this.nativeVideoTarget.addEventListener('ended', () => this.playNext())
    this.nativeVideoTarget.addEventListener('playing', () => {
      this.markPlaylistPlayed()
      this.scheduleEndChyron()
      this.updatePlayPauseButton()
    })
    this.nativeVideoTarget.addEventListener('pause', () => this.updatePlayPauseButton())
    this.nativeVideoTarget.addEventListener('timeupdate', () => this.updateProgress())
    this.nativeVideoTarget.addEventListener('loadedmetadata', () => this.updateProgress())

    // Show custom controls
    if (this.hasControlsTarget) {
      this.controlsTarget.style.display = 'flex'
      this.showControlsTemporarily()
    }

    // Hide AirPlay button if not supported
    if (this.hasAirplayBtnTarget && !this.nativeVideoTarget.webkitShowPlaybackTargetPicker) {
      this.airplayBtnTarget.style.display = 'none'
    }

    await this.loadNativeVideo()
  }

  async loadNativeVideo() {
    const video = this.currentVideo
    if (!video) return

    try {
      console.log('Loading stream for:', video.dbId)

      // Check if video is ready or needs processing
      const ready = await this.waitForVideoReady(video.dbId)
      if (!ready) {
        this.fallbackToYouTube()
        return
      }

      // Video is ready, play it
      this.hideLoading()
      this.nativeVideoTarget.src = `/streams/${video.dbId}`
      this.nativeVideoTarget.play()
      this.updateMediaSession()
    } catch (e) {
      console.error('Stream load failed:', e)
      this.hideLoading()
      alert(`Stream load error: ${e.message}\n\nFalling back to YouTube`)
      this.fallbackToYouTube()
    }
  }

  async waitForVideoReady(videoId) {
    const maxAttempts = 60  // 2 minutes max wait
    let attempts = 0

    this.showLoading(`Preparing "${this.currentVideo.title}"...`)

    // First, trigger processing by hitting the stream endpoint
    // Use redirect: manual to detect if we get a redirect (video ready) vs 202 (processing)
    const triggerResponse = await fetch(`/streams/${videoId}`, { redirect: 'manual' })
    if (triggerResponse.type === 'opaqueredirect' || triggerResponse.status === 302) {
      // Video is already ready (got redirect)
      return true
    }

    // Video is processing (got 202), poll status
    while (attempts < maxAttempts) {
      const response = await fetch(`/streams/${videoId}/status`)
      const data = await response.json()

      if (data.status === 'ready') {
        return true
      }

      if (data.status === 'error') {
        console.error('Video processing failed:', data.error)
        return false
      }

      // Still processing, wait and retry
      attempts++
      this.showLoading(`Preparing "${this.currentVideo.title}"... (${attempts}s)`)
      await this.sleep(2000)
    }

    console.error('Video processing timed out')
    return false
  }

  sleep(ms) {
    return new Promise((resolve) => setTimeout(resolve, ms))
  }

  showLoading(text) {
    if (this.hasLoadingTarget) {
      this.loadingTarget.style.display = 'flex'
      if (this.hasLoadingTextTarget) {
        this.loadingTextTarget.textContent = text
      }
    }
  }

  hideLoading() {
    if (this.hasLoadingTarget) {
      this.loadingTarget.style.display = 'none'
    }
  }

  fallbackToYouTube() {
    this.useNativeVideo = false
    this.element.classList.remove('native-video')
    this.nativeVideoTarget.style.display = 'none'
    this.videoTarget.style.display = 'block'
    this.loadYouTubeAPI()
  }

  // YouTube iframe player (desktop)
  loadYouTubeAPI() {
    if (window.YT && window.YT.Player) {
      this.initPlayer()
      return
    }

    window.onYouTubeIframeAPIReady = () => this.initPlayer()

    const script = document.createElement('script')
    script.src = 'https://www.youtube.com/iframe_api'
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

  onPlayerReady() {
    this.showChyron()
  }

  onStateChange(event) {
    switch (event.data) {
    case YT.PlayerState.PLAYING:
      this.markPlaylistPlayed()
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
    this.artistTarget.textContent = video.artist || ''
    if (this.hasAlbumTarget) {
      this.albumTarget.textContent = video.album || ''
      this.albumTarget.style.display = video.album ? 'block' : 'none'
    }
    this.chyronTarget.classList.add('visible')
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
      album: video.album || 'MTV',
      artwork: video.thumbnail ? [{ src: video.thumbnail, sizes: '512x512', type: 'image/jpeg' }] : []
    })

    navigator.mediaSession.setActionHandler('nexttrack', () => this.playNext())
  }

  hideChyron() {
    this.chyronTarget.classList.remove('visible')
  }

  scheduleEndChyron() {
    const video = this.currentVideo
    if (!video || !video.duration) return

    if (this.endChyronTimeout) {
      clearTimeout(this.endChyronTimeout)
      this.endChyronTimeout = null
    }

    const showTime = (video.duration - 10) * 1000
    if (showTime > 0) {
      this.endChyronTimeout = setTimeout(() => {
        this.showChyron()
      }, showTime)
    }
  }

  markPlaylistPlayed() {
    if (this.playlistMarkedPlayed) return
    this.playlistMarkedPlayed = true
    patch(`/playlists/${this.playlistIdValue}/play`)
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

    this.updateUrl()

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

  updateUrl() {
    const video = this.currentVideo
    if (!video) return

    let url = `${this.baseUrlValue}/${video.position}`
    if (this.shuffleValue) url += '?shuffle=true'

    history.replaceState({}, '', url)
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

  // Custom controls methods
  toggleControls(event) {
    // Don't toggle if clicking on controls themselves
    if (event.target.closest('.custom-controls')) return

    if (this.hasControlsTarget) {
      this.controlsTarget.classList.toggle('visible')
      this.clearControlsTimeout()

      if (this.controlsTarget.classList.contains('visible')) {
        this.scheduleControlsHide()
      }
    }
  }

  showControlsTemporarily() {
    if (this.hasControlsTarget) {
      this.controlsTarget.classList.add('visible')
      this.scheduleControlsHide()
    }
  }

  scheduleControlsHide() {
    this.clearControlsTimeout()
    this.controlsHideTimeout = setTimeout(() => {
      if (this.hasControlsTarget) {
        this.controlsTarget.classList.remove('visible')
      }
    }, 3000)
  }

  clearControlsTimeout() {
    if (this.controlsHideTimeout) {
      clearTimeout(this.controlsHideTimeout)
      this.controlsHideTimeout = null
    }
  }

  togglePlay() {
    if (!this.hasNativeVideoTarget) return

    if (this.nativeVideoTarget.paused) {
      this.nativeVideoTarget.play()
    } else {
      this.nativeVideoTarget.pause()
    }
    this.showControlsTemporarily()
  }

  updatePlayPauseButton() {
    if (!this.hasPlayPauseTarget || !this.hasNativeVideoTarget) return

    if (this.nativeVideoTarget.paused) {
      this.playPauseTarget.classList.remove('playing')
    } else {
      this.playPauseTarget.classList.add('playing')
    }
  }

  updateProgress() {
    if (!this.hasNativeVideoTarget) return

    const video = this.nativeVideoTarget
    const duration = video.duration || 0
    const currentTime = video.currentTime || 0
    const percent = duration > 0 ? (currentTime / duration) * 100 : 0

    if (this.hasProgressFillTarget) {
      this.progressFillTarget.style.width = `${percent}%`
    }

    if (this.hasProgressSliderTarget && !this.isSeeking) {
      this.progressSliderTarget.value = percent
    }

    if (this.hasTimeDisplayTarget) {
      this.timeDisplayTarget.textContent = `${this.formatTime(currentTime)} / ${this.formatTime(duration)}`
    }
  }

  onSliderInput(event) {
    this.isSeeking = true
    this.showControlsTemporarily()

    const percent = parseFloat(event.target.value)
    if (this.hasProgressFillTarget) {
      this.progressFillTarget.style.width = `${percent}%`
    }
  }

  onSliderChange(event) {
    if (!this.hasNativeVideoTarget) return

    const percent = parseFloat(event.target.value)
    const duration = this.nativeVideoTarget.duration || 0
    this.nativeVideoTarget.currentTime = (percent / 100) * duration
    this.isSeeking = false
    this.showControlsTemporarily()
  }

  seek(event) {
    if (!this.hasNativeVideoTarget) return

    const rect = event.currentTarget.getBoundingClientRect()
    const percent = (event.clientX - rect.left) / rect.width
    const duration = this.nativeVideoTarget.duration || 0
    this.nativeVideoTarget.currentTime = percent * duration
    this.showControlsTemporarily()
  }

  airplay() {
    if (this.hasNativeVideoTarget && this.nativeVideoTarget.webkitShowPlaybackTargetPicker) {
      this.nativeVideoTarget.webkitShowPlaybackTargetPicker()
    }
    this.showControlsTemporarily()
  }

  formatTime(seconds) {
    if (!seconds || !isFinite(seconds)) return '0:00'

    const mins = Math.floor(seconds / 60)
    const secs = Math.floor(seconds % 60)
    return `${mins}:${secs.toString().padStart(2, '0')}`
  }
}
