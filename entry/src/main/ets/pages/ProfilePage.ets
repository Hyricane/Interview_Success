import { auth, http, UserInfoKey } from '../commons/utils'
import { User } from '../models'
import { HcLoadingDialog, HcNavBar } from '../commons/components'
import { promptAction } from '@kit.ArkUI'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { fileIo } from '@kit.CoreFileKit'
import { FormData } from '@ohos/axios'
import image from '@ohos.multimedia.image'

@Entry
@Component
struct ProfilePage {

  @StorageProp(UserInfoKey) user: User = {} as User
  dialog: CustomDialogController = new CustomDialogController({
    builder: HcLoadingDialog({ message: '更新中...' }),
    customStyle: true,
    alignment: DialogAlignment.Center
  })

  async updateNickName() {
    await http.request<User, User>({
      url: 'userInfo/profile',
      method: 'post',
      data: {
        nickName: this.user.nickName
      } as User
    })
    promptAction.showToast({ message: '更新昵称成功' })
    auth.setUser(this.user)
  }
  async updateAvatar() {
    // 1. 选择相册照片
    // 选择照片配置
    const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions()
    photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE
    photoSelectOptions.maxSelectNumber = 1
    // 选择照片对象
    const photoPicker = new photoAccessHelper.PhotoViewPicker()
    const photoResult = await photoPicker.select(photoSelectOptions)
    const uri = photoResult.photoUris[0]

    // 2. 拷贝照片  鸿蒙中不允许直接上传相册照片
    this.dialog.open()
    // 2. 拷贝选择的图片到应用沙箱
    const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY) // a.jpg
    const filePath = getContext(this).cacheDir + '/' + file.name // a.jpg
    //压缩图片质量
    const imageSource = image.createImageSource(file.fd)
    const arrayBuffer = await image.createImagePacker()
      .packToData(imageSource,{quality:30,format:'image/jpeg'})

    const newFile = fileIo.openSync(filePath,fileIo.OpenMode.READ_WRITE|fileIo.OpenMode.CREATE)

    fileIo.writeSync(newFile.fd,arrayBuffer)

    fileIo.closeSync(file.fd)
    fileIo.closeSync(newFile.fd)
    // 3. 上传    http.createHttp()      request.uploadFile()
    // http.request() 基于axios封装的 既能请求又能上传
    let fm = new FormData()
    // FormData格式的数据 如果想要添加字段 用的append
    fm.append('file', `internal://cache/${newFile.name}`) // 固定格式

    await http.request<null, FormData>({
      url: 'userInfo/avatar',
      method: 'post',
      //! 这次后端接口要的是FormData格式的数据
      data: fm,
      //! 上下文
      context: getContext(),
      //! 添加头信息
      headers: { 'Content-Type': 'multipart/form-data' },
    })

    // 更新本地的头像
    const res = await http.request<User>({ url: 'userInfo' })
    this.user.avatar = res.avatar // 将服务器头像存this.user.avatar  更新页面
    auth.setUser(this.user) // 更新持久化

    this.dialog.close() // 关
  }

  build() {
    Column() {
      HcNavBar({ title: '编辑资料', showRightIcon: false })
      List() {
        ListItem() {
          Row() {
            Text('头像')
            Image(this.user.avatar || $r('app.media.ic_mine_avatar'))
              .alt($r('app.media.ic_mine_avatar'))
              .width(40)
              .aspectRatio(1)
              .borderRadius(20)
              .border({ width: 0.5, color: $r('app.color.common_gray_border') })
              .onClick(() => {
                // TODO 更新头像
                this.updateAvatar()
              })
          }
          .width('100%')
          .height(60)
          .justifyContent(FlexAlign.SpaceBetween)
        }

        ListItem() {
          Row() {
            Text('昵称')
            TextInput({ text: this.user.nickName })
              .fontColor($r('app.color.common_gray_03'))
              .textAlign(TextAlign.End)
              .layoutWeight(1)
              .padding(0)
              .height(60)
              .backgroundColor($r('app.color.white'))
              .borderRadius(0)
              .onChange((value) => this.user.nickName = value)
              .onSubmit(() => {
                // TODO 更新昵称
                this.updateNickName()
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
        }
      }
      .width('100%')
      .height('100%')
      .padding({
        left: 35,
        right: 35,
        top: 15,
        bottom: 15
      })
      .divider({ strokeWidth: 0.5, color: $r('app.color.common_gray_bg') })
    }
  }
}