import { common, ConfigurationConstant } from "@kit.AbilityKit";
import { COLOR_KEY } from "../constants";
export class Theme{
  initTheme(){
    //主题模式持久化
    PersistentStorage.persistProp<ConfigurationConstant.ColorMode>(COLOR_KEY,
    ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT)//第一次加载默认浅色
    const color = AppStorage.get<ConfigurationConstant.ColorMode>(COLOR_KEY)
    this.setTheme(color!)//初始化获取上一次设置的主题
  }

  setTheme(colorMode:ConfigurationConstant.ColorMode){
    AppStorage.set<ConfigurationConstant.ColorMode>(COLOR_KEY, colorMode)//持久化存储主题
    const ctx = AppStorage.get<Context>('context')
    ctx?.getApplicationContext().setColorMode(colorMode)
    // config.colorMode 只有 COLOR_MODE_DARK 和 COLOR_MODE_LIGHT , 也就是可以判断是否是暗色
    AppStorage.setOrCreate('isDark',
      (ctx as common.UIAbilityContext).config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK)
  }

  setDark(){
    this.setTheme(ConfigurationConstant.ColorMode.COLOR_MODE_DARK)
  }

  setLight(){
    this.setTheme(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT)
  }

  notSet(){
    this.setTheme(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET)
  }
}

export const theme = new Theme()