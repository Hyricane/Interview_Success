import { logger } from '../../commons/utils'
import { media } from '@kit.MediaKit'
import { fileIo } from '@kit.CoreFileKit'
import { InterviewAudioItem } from '../../models'
@Component
export struct AudioPlayer {
  @State
  playing: boolean = false
  @Prop item: InterviewAudioItem = {} as InterviewAudioItem
  avPlayer?: media.AVPlayer
  playFile?: fileIo.File
  starting: boolean = false
  cancelled: boolean = false
  @State total: number = 0
  @State value: number = 0

  async startPlay(): Promise<void> {
    if (this.starting || this.playing) {
      return
    }
    this.starting = true
    this.cancelled = false
    let file: fileIo.File | undefined = undefined
    let player: media.AVPlayer | undefined = undefined
    try {
      file = await fileIo.open(this.item.path, fileIo.OpenMode.READ_ONLY)
      if (this.cancelled) {
        return
      }
      const avPlayer: media.AVPlayer = await media.createAVPlayer()
      player = avPlayer
      if (this.cancelled) {
        return
      }
      avPlayer.on('stateChange', state => {
        if (this.avPlayer !== avPlayer) {
          return
        }
        if (state === 'initialized') {
          avPlayer.prepare()
        } else if (state === 'prepared') {
          avPlayer.loop = true
          this.total = avPlayer.duration
          avPlayer.play()
        }
      })
      // 当前播放时间改变
      avPlayer.on('timeUpdate', (time) => {
        if (this.avPlayer === avPlayer) {
          this.value = time
        }
      })
      avPlayer.url = `fd://${file.fd}`
      this.avPlayer = avPlayer
      this.playFile = file
      this.playing = true
    } catch (e) {
      logger.error('startPlay', JSON.stringify(e))
    } finally {
      this.starting = false
      if (file && this.playFile !== file) {
        await this.releasePlayer(player, file)
      }
    }
  }

  async releasePlayer(player: media.AVPlayer | undefined, file: fileIo.File): Promise<void> {
    try {
      if (player) {
        await player.release()
      }
    } finally {
      await fileIo.close(file)
    }
  }

  async stopPlay(): Promise<void> {
    this.cancelled = true
    const player = this.avPlayer
    const file = this.playFile
    this.avPlayer = undefined
    this.playFile = undefined
    this.playing = false
    if (file) {
      await this.releasePlayer(player, file)
    }
  }

  aboutToAppear(): void {
    if (this.playing) {
      this.stopPlay()
    }
  }

  build() {
    Column({ space: 20 }) {
      Image($r('app.media.ic_mine_audio'))
        .width(100)
        .aspectRatio(1)
      Text(this.item.name)
        .fontSize(18)

      Row({ space: 20 }) {
        Image(!this.playing ? $r('sys.media.ohos_ic_public_play') : $r('sys.media.ohos_ic_public_pause'))
          .width(24)
          .aspectRatio(1)
          .onClick(() => {
            if (!this.playing) {
              this.startPlay()
            } else {
              this.stopPlay()
            }
          })
        Progress({ value: this.value, total: this.total })
          .layoutWeight(1)
          .margin({ top: 20, bottom: 20 })
      }
      .width('80%')
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.white'))
    .onDisAppear(() => {
      this.stopPlay()
    })
  }
}