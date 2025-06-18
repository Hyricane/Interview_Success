import { promptAction, router } from '@kit.ArkUI';
import { HcNavBar } from '../commons/components';
import { auth } from '../commons/utils/Auth';
import { theme } from '../commons/utils/Theme';
import { User } from '../models';
import { SettingsThemeDialog } from '../views/Settings/SettingsThemeDialog';
import { fileIo, storageStatistics } from '@kit.CoreFileKit';
import { bundleManager, common } from '@kit.AbilityKit';

export interface Tool {
  icon?: ResourceStr
  name: string
  value?: string
  onClick?: () => void,
  radius?: 0 | 1 | 2
}

@Entry
@Component
struct SettingsPage {
  @State versionName:string = ''
  @State cache: string = ''
  dialog = new CustomDialogController({
    builder: SettingsThemeDialog(),
    alignment: DialogAlignment.Bottom
  })

  //跳转设置
  goSetting(){
    //startAbility 启动app
    (getContext() as common.UIAbilityContext).startAbility({
      //跳转app的包名
      bundleName:'com.huawei.hmos.setting',
      //跳转到哪个ability
      abilityName:'com.huawei.hmos.settings.MainAbility',
      //跳转app到ability中的指定页面
      uri:'application_info_entry',
      //跳转app到ability中的指定页面 携带参数
      parameters:{
        pushParams: 'com.tencent.interview_success'
      }
    })
  }

  calcCache() {
    storageStatistics.getCurrentBundleStats()
      .then(res => {
        this.cache = (res.cacheSize / (1000 * 1000)).toFixed(2) + 'MB'
      })
  }

  clearCache(){
    //清理模块内缓存(entry)
    const cache = getContext().cacheDir
    if (fileIo.accessSync(cache)) {
      fileIo.rmdirSync(cache)
    }
    //清理应用内缓存
    const cache_app = getContext().getApplicationContext().cacheDir
    if (fileIo.accessSync(cache_app)) {
      fileIo.rmdirSync(cache_app)
    }
    promptAction.showToast({message:'缓存清除成功'})
    this.calcCache()
  }

  onPageShow(): void {
    this.calcCache()
  }

  async getAppVersion(){
    const res = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION)

    this.versionName = 'v'+res.versionName
  }

  @Builder
  toolsBuilder(tool: Tool) {
    Row() {
      if (tool.icon) {
        Image(tool.icon)
          .width(16)
          .aspectRatio(1)
          .margin({ right: 12 })
      }
      Text(tool.name)
        .fontSize(16)
      Blank()
      if (tool.value) {
        Text(tool.value)
          .fontSize(14)
          .fontColor($r('app.color.common_gray_01'))
          .margin({ right: 10 })
      }
      Image($r('sys.media.ohos_ic_public_arrow_right'))
        .width(18)
        .aspectRatio(1)
        .fillColor($r('app.color.common_gray_01'))
    }
    .height(50)
    .width('100%')
    .backgroundColor($r('app.color.white'))
    .padding({ left: 16, right: 10 })
    .borderRadius({
      topLeft: tool.radius === 1 ? 8 : 0,
      topRight: tool.radius === 1 ? 8 : 0,
      bottomLeft: tool.radius === 2 ? 8 : 0,
      bottomRight: tool.radius === 2 ? 8 : 0
    })
    .onClick(() => {
      tool.onClick && tool.onClick()
    })
  }

  aboutToAppear(): void {
    theme.initTheme()
    theme.setLight()


  }

  build() {
    Column() {
      HcNavBar({ title: '设置', showRightIcon: false, showBorder: true })
      Column({ space: 0.5 }) {
        Blank()
          .height(15)
        this.toolsBuilder({
          name: '编辑资料', radius: 1, onClick: () => {
            auth.checkAuth({
              url: 'pages/ProfilePage'
            })
          }
        })
        this.toolsBuilder({ name: '账号设置', radius: 2 })
        Blank()
          .height(15)
        this.toolsBuilder({ name: '消息推送', radius: 1 })
        this.toolsBuilder({
          name: '深色模式',
          value: '已关闭',
          radius: 1,
          onClick: () => {
            // TODO 设置主题
            this.dialog.open()
          }
        })
        this.toolsBuilder({
          name: '清除应用缓存', value: this.cache, onClick: () => {
            // TODO 清除缓存
            this.calcCache()
          }
        })
        this.toolsBuilder({ name: '当前版本', value: this.versionName, radius: 2 })
        Blank()
          .height(15)
        Text('退出账号')
          .height(50)
          .fontColor($r('app.color.common_main_color'))
          .opacity(0.6)
          .onClick(async () => {
            auth.setUser({} as User)
            router.back()
          })
      }
      .layoutWeight(1)
      .padding({ right: 15, left: 15 })
      .backgroundColor($r('app.color.common_gray_bg'))
    }
  }
}