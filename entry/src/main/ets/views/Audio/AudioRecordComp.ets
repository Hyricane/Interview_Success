import { media } from '@kit.MediaKit'
import { fileIo } from '@kit.CoreFileKit'
import { InterviewAudioItem, User } from '../../models'
import { auth } from '../../commons/utils'

@Component
export struct AudioRecordComp {
  @StorageProp('bottomHeight') bottomHeight: number = 0
  avRecorder?: media.AVRecorder
  recordFile?: fileIo.File
  busy: boolean = false
  disposed: boolean = false
  filePath: string = ''
  timer?: number
  @State maxAmplitude: number = 0
//标记录音是否开始
  @State isRecording:boolean = false
  startTime: number = 0

  saveToRDB = (item: InterviewAudioItem) => {}

  aboutToDisappear(): void {
    this.disposed = true
    if (this.isRecording && !this.busy) {
      this.stopRecord()
    }
  }

  async startRecord(): Promise<void> {
    // 1. 准备一个文件接收录音
    const ctx = getContext(this)
    const filePath = ctx.filesDir + '/' + Date.now() + '.m4a'
    const file: fileIo.File = await fileIo.open(filePath, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE)
    let recorder: media.AVRecorder | undefined = undefined
    try {
      if (this.disposed) {
        return
      }
      const avRecorder: media.AVRecorder = await media.createAVRecorder()
      recorder = avRecorder
      await avRecorder.prepare(this.recordConfig(file.fd))
      if (this.disposed) {
        return
      }
      await avRecorder.start()
      if (this.disposed) {
        return
      }
      // 每100ms获取一下声音振幅
      this.timer = setInterval(async () => {
        const amplitude: number = await avRecorder.getAudioCapturerMaxAmplitude()
        if (!this.disposed && this.avRecorder === avRecorder) {
          this.maxAmplitude = amplitude
        }
      }, 100)
      this.filePath = filePath
      this.recordFile = file
      this.avRecorder = recorder
      this.isRecording = true
      this.startTime = Date.now()
    } finally {
      if (this.recordFile !== file) {
        await this.releaseRecorder(recorder, file)
      }
    }
  }

  recordConfig(fd: number): media.AVRecorderConfig {
    // 2. 准备录音配置对象
    const config: media.AVRecorderConfig = {
      audioSourceType: media.AudioSourceType.AUDIO_SOURCE_TYPE_MIC,
      profile: {
        audioBitrate: 100000, // 音频比特率
        audioChannels: 1, // 音频声道数
        audioCodec: media.CodecMimeType.AUDIO_AAC, // 音频编码格式，当前只支持aac
        audioSampleRate: 48000, // 音频采样率
        fileFormat: media.ContainerFormatType.CFT_MPEG_4A, // 封装格式，当前只支持m4a
      },
      url: `fd://${fd}`
    }
    return config
  }

  async releaseRecorder(recorder: media.AVRecorder | undefined, file: fileIo.File): Promise<void> {
    try {
      if (recorder) {
        await recorder.release()
      }
    } finally {
      await fileIo.close(file)
    }
  }

  async stopRecord(): Promise<void> {
    const recorder = this.avRecorder
    const file = this.recordFile
    if (recorder && file) {
      clearInterval(this.timer)
      try {
        await recorder.stop()
      } finally {
        this.avRecorder = undefined
        this.recordFile = undefined
        if (!this.disposed) {
          this.isRecording = false
          this.maxAmplitude = 0
        }
        await this.releaseRecorder(recorder, file)
      }
    }
  }

  build() {
    Column() {
      AudioBoComp({ maxAmplitude: this.maxAmplitude })
      Row() {
        Image($r('sys.media.ohos_ic_public_voice'))
          .width(24)
          .aspectRatio(1)
          .fillColor($r('app.color.white'))
          .onClick(async () => {
            if (this.busy) {
              return
            }
            this.busy = true
            try {
              if (this.isRecording) {
                await this.stopRecord()

                const duration: number = Date.now() - this.startTime
                const stat: fileIo.Stat = await fileIo.stat(this.filePath)
                let date = new Date()
                let name = `${date.getFullYear()}年${date.getMonth()+1}月${date.getDate()}日_${date.getHours()}时${date.getMinutes()}分${date.getSeconds()}秒`
                this.saveToRDB({
                  id: null,
                  name:name,//名字
                  path:this.filePath,// 路径
                  duration:duration,// 时长
                  size:stat.size,//文件大小
                  user_id:auth.getUser().id,//用户id
                  create_time:Date.now()//创建事件
                })
              }else {
                await this.startRecord()
              }
            } finally {
              this.busy = false
            }
          })
      }
      .justifyContent(FlexAlign.Center)
      .height(50)
      .width(50)
      .borderRadius(25)
      .margin({ top: 20 })
      .backgroundColor($r('app.color.black'))
    }
    .width('100%')
    .height(240)
    .backgroundColor($r('app.color.common_gray_bg'))
    .padding({ bottom: this.bottomHeight, left: 80, right: 80, top: 20 })
  }
}

@Component
export struct AudioBoComp {
  @Prop @Watch('onChange') maxAmplitude: number
  @State per: number = 0

  onChange() {
    animateTo({ duration: 100 }, () => {
      if (this.maxAmplitude < 500) {
        this.per = 0
      } else if (this.maxAmplitude > 30000) {
        this.per = 1
      } else {
        this.per = this.maxAmplitude / 30000
      }
    })
  }

  build() {
    Row({ space: 5 }) {
      ForEach(Array.from({ length: 30 }), () => {
        Column()
          .layoutWeight(1)
          .height(this.per * 100 * Math.random())
          .backgroundColor($r('app.color.common_blue'))
      })
    }
    .width('100%')
    .height(100)
    .backgroundColor($r('app.color.common_gray_bg'))
  }
}