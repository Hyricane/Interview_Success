// import {fullScreen as xx} from './FullScreen'

// 实际开发中 一般目录中会准备一个index
// 如果是index中的内容导出了  使用时不需要找到index这个文件 直接通过utils即可使用

// export const money = 10000

// index.ets  统一导出
// 导入了fullScreen  又导出
export * from './FullScreen'

export * from './Logger'

export * from './StatusBar'

export * from './Http'

export * from './FormatTime'

export * from './Auth'

export * from './History'

export * from './ClockIn'

export * from './permission'

export * from './Theme'

export const calcPercentage = (done: number, total: number) => {
  return Math.round(done / total * 100) + '%'
}

// export const fullScreen = xx
