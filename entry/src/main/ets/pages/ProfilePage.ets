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

    if (!uri) {
      return
    }
    this.dialog.open()
    try {
      const fileName: string = await this.cacheAvatar(uri)
      await this.uploadAvatar(fileName)
    } finally {
      this.dialog.close()
    }
  }

  async cacheAvatar(uri: string): Promise<string> {
    const cacheDir: string = getContext(this).cacheDir
    const file: fileIo.File = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY)
    try {
      const source: image.ImageSource = image.createImageSource(file.fd)
      let data: ArrayBuffer
      try {
        const packer: image.ImagePacker = image.createImagePacker()
        try {
          data = await packer.packToData(source, { quality: 30, format: 'image/jpeg' })
        } finally {
          await packer.release()
        }
      } finally {
        await source.release()
      }

      const output: fileIo.File = await fileIo.open(cacheDir + '/' + file.name,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE)
      try {
        await fileIo.write(output.fd, data)
        return output.name
      } finally {
        await fileIo.close(output)
      }
    } finally {
      await fileIo.close(file)
    }
  }

  async uploadAvatar(fileName: string): Promise<void> {
    // 3. 上传    http.createHttp()      request.uploadFile()
    // http.request() 基于axios封装的 既能请求又能上传
    let fm = new FormData()
    // FormData格式的数据 如果想要添加字段 用的append
    fm.append('file', `internal://cache/${fileName}`) // 固定格式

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