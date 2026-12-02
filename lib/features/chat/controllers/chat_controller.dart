import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/chat/domain/models/conversation_model.dart';
import 'package:sixam_mart_store/features/chat/domain/models/message_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/chat/domain/services/chat_service_interface.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';

class ChatController extends GetxController implements GetxService {
  final ChatServiceInterface chatServiceInterface;
  ChatController({required this.chatServiceInterface});

  List<bool>? _showDate;
  List<bool>? get showDate => _showDate;

  List<XFile>? _imageFiles;
  List<XFile>? get imageFiles => _imageFiles;

  bool _isSendButtonActive = false;
  bool get isSendButtonActive => _isSendButtonActive;

  final bool _isSeen = false;
  bool get isSeen => _isSeen;

  final bool _isSend = true;
  bool get isSend => _isSend;

  bool _isMe = false;
  bool get isMe => _isMe;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<XFile>? _chatImage = [];
  List<XFile>? get chatImage => _chatImage;

  int? _pageSize;
  int? get pageSize => _pageSize;

  int? _offset;
  int? get offset => _offset;

  ConversationsModel? _conversationModel;
  ConversationsModel? get conversationModel => _conversationModel;

  ConversationsModel? _searchConversationModel;
  ConversationsModel? get searchConversationModel => _searchConversationModel;

  MessageModel? _messageModel;
  MessageModel? get messageModel => _messageModel;
  bool messagesLoadFailed = false;
  bool conversationsLoadFailed = false;
  int _messageRequest = 0;

  Future<void> getConversationList(int offset) async {
    _searchConversationModel = null;
    conversationsLoadFailed = false;
    try {
      ConversationsModel? conversationModel = await chatServiceInterface
          .getConversationList(offset);
      conversationsLoadFailed = conversationModel == null;
      if (conversationModel != null) {
        if (offset == 1 || _conversationModel == null) {
          _conversationModel = conversationModel;
        } else {
          _conversationModel!.totalSize = conversationModel.totalSize;
          _conversationModel!.offset = conversationModel.offset;
          _conversationModel!.conversations!.addAll(
            conversationModel.conversations!,
          );
        }
      }
    } catch (_) {
      conversationsLoadFailed = true;
    } finally {
      update();
    }
  }

  Future<void> searchConversation(String name) async {
    _searchConversationModel = null;
    conversationsLoadFailed = false;
    update();
    try {
      ConversationsModel? searchConversationModel = await chatServiceInterface
          .searchConversationList(name);
      if (searchConversationModel != null) {
        _searchConversationModel = searchConversationModel;
      } else {
        conversationsLoadFailed = true;
      }
    } catch (_) {
      conversationsLoadFailed = true;
    } finally {
      update();
    }
  }

  void removeSearchMode() {
    _searchConversationModel = null;
    update();
  }

  Future<void> getMessages(
    int offset,
    NotificationBodyModel notificationBody,
    User? user,
    int? conversationID, {
    bool firstLoad = false,
  }) async {
    final int request = ++_messageRequest;
    messagesLoadFailed = false;
    if (firstLoad) {
      _messageModel = null;
    }
    try {
      MessageModel? messageModel = await chatServiceInterface.processGetMessage(
        offset,
        notificationBody,
        conversationID,
      );
      if (request != _messageRequest) return;
      messagesLoadFailed = messageModel == null;
      if (messageModel != null) {
        if (offset == 1) {
          _messageModel = messageModel;
          if (_messageModel!.conversation == null && user != null) {
            // Existing threads already carry both participants. An optional
            // profile refresh must not hold their messages behind a spinner.
            if (Get.find<ProfileController>().profileModel == null) {
              await Get.find<ProfileController>().getProfile();
              if (request != _messageRequest) return;
            }
            _messageModel!.conversation = Conversation(
              sender: User(
                id: Get.find<ProfileController>().profileModel?.id,
                imageFullUrl:
                    Get.find<ProfileController>().profileModel?.imageFullUrl,
                fName: Get.find<ProfileController>().profileModel?.fName,
                lName: Get.find<ProfileController>().profileModel?.lName,
              ),
              receiver: user,
            );
          } else if (_messageModel!.conversation != null &&
              _messageModel!.conversation!.receiverType == 'vendor') {
            User? receiver = _messageModel!.conversation!.receiver;
            _messageModel!.conversation!.receiver =
                _messageModel!.conversation!.sender;
            _messageModel!.conversation!.sender = receiver;
          }
        } else if (_messageModel != null) {
          _messageModel!.totalSize = messageModel.totalSize;
          _messageModel!.offset = messageModel.offset;
          _messageModel!.messages!.addAll(messageModel.messages!);
        }
      }
    } catch (_) {
      if (request == _messageRequest) messagesLoadFailed = true;
    } finally {
      if (request == _messageRequest) {
        update();
      }
    }
  }

  Future<bool> sendMessage({
    required String message,
    required NotificationBodyModel? notificationBody,
    required int? conversationId,
  }) async {
    if (_isLoading) return false;
    bool isSuccess = false;
    _isLoading = true;
    update();

    try {
      List<MultipartBody> chatImage = chatServiceInterface.processMultipartBody(
        _chatImage!,
      );
      final Conversation? conversation = _messageModel?.conversation;
      final String? counterpartyType = conversation?.receiverType == 'vendor'
          ? conversation?.senderType
          : conversation?.receiverType;
      final NotificationBodyModel? destination =
          conversationId != null && counterpartyType != null
          ? NotificationBodyModel(
              type: counterpartyType,
              conversationId: conversationId,
            )
          : notificationBody;
      MessageModel? messageModel = await chatServiceInterface
          .processSendMessage(destination, chatImage, message, conversationId);

      if (messageModel != null) {
        _imageFiles = [];
        _chatImage = [];
        _isSendButtonActive = false;
        _isLoading = false;
        _messageModel = messageModel;
        if (_messageModel!.conversation != null &&
            _messageModel!.conversation!.receiverType == 'vendor') {
          User? receiver = _messageModel!.conversation!.receiver;
          _messageModel!.conversation!.receiver =
              _messageModel!.conversation!.sender;
          _messageModel!.conversation!.sender = receiver;
        }
        isSuccess = true;
      }
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    } finally {
      _isLoading = false;
      update();
    }
    return isSuccess;
  }

  void pickImage(bool isRemove) async {
    if (isRemove) {
      _imageFiles = [];
      _chatImage = [];
    } else {
      _imageFiles = await ImagePicker().pickMultiImage(imageQuality: 40);
      if (_imageFiles != null) {
        _chatImage = imageFiles;
        _isSendButtonActive = true;
      }
    }
    update();
  }

  void removeImage(int index) {
    chatImage!.removeAt(index);
    update();
  }

  void toggleSendButtonActivity() {
    _isSendButtonActive = !_isSendButtonActive;
    update();
  }

  void setImageList(List<XFile> images) {
    _imageFiles = [];
    _imageFiles = images;
    _isSendButtonActive = true;
    update();
  }

  void setIsMe(bool value) {
    _isMe = value;
  }
}
