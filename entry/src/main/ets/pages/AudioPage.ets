import { permission } from '../commons/utils/permission';
import { promptAction, router } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { media } from '@kit.MediaKit';

@Entry
@Component
struct AudioPage {

  @State message: string = 'Hello World';
  avRecorder?: media.AVRecorder
  fd?: number
  filePath?: string

  async aboutToAppear(){
    let res = await permission.requestPermissions(['ohos.permission.MICROPHONE'])
    if (res) {

    }else {
      let res2 = await promptAction.showDialog({ title: '温馨提示',
        message: '拒绝权限会导致录音功能不可用',
        buttons: [
          {
            text: '拒绝',
            color: '#000000'
          },
          {
            text: '去授权',
            color: '#000000'
          }
        ],})

      if (res2.index ==0) {
        router.back()
      }
      if (res2.index == 1) {
        let res3 = await permission.openPermissionSetting(['ohos.permission.MICROPHONE'])
        if (res3) {

        }else {
          router.back()
        }
      }
    }
  }

  async startRecord() {
    // 1. 准备一个文件接收录音
    const ctx = getContext(this)
    const filePath = ctx.filesDir + '/' + Date.now() + '.m4a'
    this.filePath = filePath
    const file = fileIo.openSync(filePath, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE)
    this.fd = file.fd
    // 2. 准备路由配置对象
    const config: media.AVRecorderConfig = {
      audioSourceType: media.AudioSourceType.AUDIO_SOURCE_TYPE_MIC,
      profile: {
        audioBitrate: 100000, // 音频比特率
        audioChannels: 1, // 音频声道数
        audioCodec: media.CodecMimeType.AUDIO_AAC, // 音频编码格式，当前只支持aac
        audioSampleRate: 48000, // 音频采样率
        fileFormat: media.ContainerFormatType.CFT_MPEG_4A, // 封装格式，当前只支持m4a
      },
      url: `fd://${file.fd}`
    }
    // 3. 开始录制
    const avRecorder = await media.createAVRecorder()
    await avRecorder.prepare(config)
    await avRecorder.start()
    this.avRecorder = avRecorder
  }

  async stopRecord() {
    if (this.avRecorder) {
      await this.avRecorder.stop()
      await this.avRecorder.release()
      fileIo.closeSync(this.fd)
    }
  }

  build() {
    Column() {
      Text(this.message)
        .id('AudioPageHelloWorld')
        .fontSize($r('app.float.page_text_font_size'))
        .fontWeight(FontWeight.Bold)
        .alignRules({
          center: { anchor: '__container__', align: VerticalAlign.Center },
          middle: { anchor: '__container__', align: HorizontalAlign.Center }
        })
        .onClick(() => {
          this.message = 'Welcome';
        })
      Button('开始录音')
        .onClick(() => {
          this.startRecord()
        })
      Button('结束录音')
        .onClick(() => {
          this.stopRecord()
        })
    }
    .height('100%')
    .width('100%')
  }
}