import { permission } from '../commons/utils/permission';
import { promptAction, router } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { media } from '@kit.MediaKit';
import { logger } from '../commons/utils';
import { relationalStore } from '@kit.ArkData';
interface ArticleItem{
  id:number,
  title:string,
  content:string,
  create_time:number
}
@Entry
@Component
struct AudioPage {

  @State message: string = 'Hello World';
  avRecorder?: media.AVRecorder
  fd?: number
  filePath?: string
  avPlayer?: media.AVPlayer
  @State total: number = 0
  @State value: number = 0
  @State dbList:ArticleItem[] = []
  store?: relationalStore.RdbStore
  tableName = 'article'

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
    this.createStore()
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

  async startPlay() {
    try {
      const file = fileIo.openSync(this.filePath, fileIo.OpenMode.READ_ONLY)
      const avPlayer = await media.createAVPlayer()
      avPlayer.on('stateChange', state => {
        if (state === 'initialized') {
          avPlayer.prepare()
        } else if ( state === 'prepared') {
          avPlayer.loop = true
          this.total = avPlayer.duration
          avPlayer.play()
        }
      })
      // 当前播放时间改变
      avPlayer.on('timeUpdate', (time) => {
        this.value = time
      })
      avPlayer.url = `fd://${file.fd}`
      this.avPlayer = avPlayer
    } catch (e) {
      logger.error('startPlay', JSON.stringify(e))
    }
  }

  stopPlay() {
    if (this.avPlayer) {
      this.avPlayer.stop()
      this.avPlayer.release()
    }
  }

  async stopRecord() {
    if (this.avRecorder) {
      await this.avRecorder.stop()
      await this.avRecorder.release()
      fileIo.closeSync(this.fd)
    }
  }

  async createStore(){
    this.store = await relationalStore.getRdbStore(getContext(),{
      name:'interview_tong.db',
      securityLevel:relationalStore.SecurityLevel.S1
    })

    await this.store.executeSql(`
          CREATE TABLE IF NOT EXISTS ${this.tableName} (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          content TEXT NOT NULL,
          create_time INTEGER NOT NULL
        )
    `)

    promptAction.showToast({message:'数据库创建成功'})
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
      Button('开始播放')
        .onClick(() => {
          this.startPlay()
        })
      Button('停止播放')
        .onClick(() => {
          this.stopPlay()
        })
      Progress({ total: this.total, value: this.value })
        .width('100%')
      Button('增')
        .onClick(() => {
          this.store?.insert(this.tableName, {
            id: null,
            title: '测试' + Math.random(),
            content: '我是一篇测试文章' + Math.random(),
            create_time: Date.now()
          })
        })
      Button('查')
        .onClick(async () => {
          const predicates = new relationalStore.RdbPredicates(this.tableName)//实例化一个表的查询条件
          const resultSet = await this.store?.query(predicates)//query(查询条件)
          this.total = resultSet?.rowCount || 0
          AlertDialog.show({message:this.total.toString()})
        })
      Button('查全部数据')
        .onClick(async ()=>{
          const predicates = new relationalStore.RdbPredicates(this.tableName)//实例化一个表的查询条件(谓词)
          const resultSet = await this.store?.query(predicates)
          while (resultSet?.goToNextRow()){
            const id = resultSet.getLong(resultSet.getColumnIndex('id'))
            const title = resultSet.getString(resultSet.getColumnIndex('title'))
            const content = resultSet.getString(resultSet.getColumnIndex('content'))
            const create_time = resultSet.getLong(resultSet.getColumnIndex('create_time'))

            this.dbList.push({
                id: id,
                title: title,
                content: content,
                create_time:create_time
              })
          }
          AlertDialog.show({message:JSON.stringify(this.dbList)})
        })
      Button('删')
        .onClick(()=>{
          const pre = new relationalStore.RdbPredicates(this.tableName)
          pre.equalTo('id',777)
          this.store?.deleteSync(pre)
          promptAction.showToast({message:'删除成功'})
        })
      Button('改')
        .onClick(async ()=>{
          //创建查询条件
          const pre = new relationalStore.RdbPredicates(this.tableName)
          //具体的查询条件
          pre.equalTo('id',2)
          await this.store?.update({
            id:777,
            title:'123',
            content:'测试',
            create_time:Date.now()
          },pre)

          promptAction.showToast({message:'成功修改'})
        })
      Button('删除数据库')
        .onClick(async ()=>{
          await relationalStore.deleteRdbStore(getContext(),{
            name:'interview_tong.db',
            securityLevel:relationalStore.SecurityLevel.S1
          })
          promptAction.showToast({message:'删除数据库'})
        })
    }
    .height('100%')
    .width('100%')
  }
}