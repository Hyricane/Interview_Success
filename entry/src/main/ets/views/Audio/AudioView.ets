import { HcNavBar } from '../../commons/components/HcNavBar'
import { InterviewAudioItem } from './AudioItemComp'
import { AudioItemComp } from './AudioItemComp'
import { AudioRecordComp } from './AudioRecordComp'
import { audio } from '@kit.AudioKit'
import { audioDB } from '../../commons/utils/AudioDB'
import { auth } from '../../commons/utils'

@Component
export struct AudioView {
  @State list: InterviewAudioItem[] = [{} as InterviewAudioItem, {} as InterviewAudioItem ]

  async getList(){
    const user = auth.getUser()
    const rows = await audioDB.query(user.id)
    this.list = rows
  }

  async aboutToAppear(){
    await audioDB.initStore()

    await this.getList()
  }

  build() {
    Column() {
      HcNavBar({ title: '面试录音', showRightIcon: false })
      Column() {
        List() {
          ForEach(this.list, (item: InterviewAudioItem) => {
            ListItem() {
              AudioItemComp({
                item:item
              })
            }
          })
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .layoutWeight(1)

      // 录音组件
      AudioRecordComp({
        saveToRDB:async (item: InterviewAudioItem) => {
          // 存rdb
          // AlertDialog.show({ message: JSON.stringify(item, null, 4) })
          await audioDB.insert(item)
          this.getList()
        }
      })
    }
    .width('100%')
    .height('100%')
  }
}