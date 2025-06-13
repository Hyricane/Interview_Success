import { media } from "@kit.MediaKit"
@CustomDialog
export struct WordDialog {
  controller: CustomDialogController
  avPlayer?:media.AVPlayer
  @Prop en: string = ''
  @Prop zh: string = ''
  async aboutToAppear(){
    //组件加载时创建avPlayer
    const avPlayer =await media.createAVPlayer()
    // 音频播放器进行到哪个步骤取决于当前是何状态,所以需要对状态进行监听
    avPlayer.on('stateChange',state => {
      if (state == 'initialized') {
        // 到达初始化状态(创建播放器)=>进入准备状态
        avPlayer.prepare()
      }else if (state == 'prepared'){
        // 到达准备状态=>播放
        avPlayer.loop = true
        avPlayer.play()
      }
    })
    //音频播放地址
    avPlayer.url=`https://dict.youdao.com/dictvoice?type=1&audio=${this.en}`
    //组件关闭时仍需要使用其中方法,所以转存到该钩子外
    this.avPlayer = avPlayer
  }
  //弹窗组件关闭时
  aboutToDisappear(): void {
    if (this.avPlayer) {
      // 停止播放音频
      this.avPlayer.stop()
      //释放内存
      this.avPlayer.release()
    }
  }
  build() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        Text(this.en)
          .fontSize(20)
          .fontColor($r('app.color.white'))
          .fontWeight(500)
        WordSoundComp()
      }

      Text(this.zh)
        .fontColor($r('app.color.white'))
    }
    .constraintSize({ minWidth: 175 })
    .padding({ left: 16, right: 16 })
    .height(90)
    .borderRadius(45)
    .backgroundColor('#8f000000')
    .justifyContent(FlexAlign.Center)
  }
}

@Component
struct WordSoundComp {
  @State flag: boolean = false
  timerId?: number

  aboutToAppear(): void {
    this.timerId = setInterval(() => {
      this.flag = !this.flag
    }, 500)
  }

  aboutToDisappear(): void {
    clearInterval(this.timerId)
  }

  build() {
    Image($r('sys.media.ohos_ic_public_sound'))
      .width(20)
      .aspectRatio(1)
      .fillColor(this.flag ? $r('app.color.common_green') : $r('app.color.white'))
  }
}