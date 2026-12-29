/// English text for the failure layer.
///
/// The Arabic lives next to its code in app_failure_codes.dart, and the default
/// messages in app_failure.dart. These maps hold the same entries in English,
/// keyed the same way, so a new code is added in both places at once and a
/// missing translation fails the coverage test.
library;

import 'app_failure_codes.dart';

/// رسالة إنجليزية لكل كود مشروع، بنفس مفاتيح kProjectCodes.
const Map<String, String> kProjectCodeMessagesEn = <String, String>{
  // المعاينة والمقاسات (inspection_flow).
  'inspection_exists':
      'You already have an inspection in progress. Wait for the confirmed '
          'time, or cancel it first.',
  'inspection_already_done':
      'The inspection is already done. You do not need to book again.',
  'inspection_locked':
      'The appointment is less than 24 hours away. Message us in the chat and '
          'we will reschedule it.',
  'inspection_not_cancellable':
      'The inspection is confirmed or finished, so it cannot be cancelled from '
          'here. Message us in the chat.',
  'not_inspection': 'This booking is not an inspection.',
  'address_required': 'Enter the address the inspection should go to.',
  'delivery_not_recorded':
      'Delivery has not been recorded at Omran yet. Rating opens after '
          'delivery.',
  // الدفعات
  'pay_split_missing':
      'This offer needs the payment shares before it can be approved. Contact '
          'the team.',
  'pay_split_not_100':
      'The payment shares do not add up on this offer. Contact the team.',
  'pay_split_zero_stage':
      'One payment has a zero share. Contact the team before you approve.',
  'deposit_missing': 'This offer has no deposit set. Contact the team.',
  'payment_not_payable':
      'This payment cannot be paid in its current state. Open the order '
          'payments page.',
  'no_outstanding': 'You have nothing to pay right now.',
  'not_cash_payment': 'This payment is not a cash payment at the workshop.',

  // المواعيد
  'slot_full': 'That time is full. Pick another time.',
  'slot_not_free': 'That time is not available. Pick another time.',
  'slot_taken': 'That time has been booked. Pick another time.',
  'slot_in_past': 'That time has passed. Pick a new time.',
  'visit_in_past': 'The visit time has passed. Pick a new time.',
  'booking_exists': 'This order already has a booking.',
  'visit_not_cancellable': 'We cannot cancel this visit right now. Contact the team.',
  'bad_date': 'That date is not accepted. Pick another date.',

  // العروض
  'offer_expired': 'This offer has expired.',
  'offer_not_open': 'This offer is not open for approval right now.',
  'not_current_offer': 'This is not the latest version. Open the newest offer.',
  'quote_locked':
      'The offer is locked after approval. Any change becomes a change request.',
  'quote_already_sent': 'This offer has already been sent to the customer.',
  'quote_not_found': 'We cannot find this offer.',
  'quote_required': 'You need an approved quote first.',
  'quote_has_no_items': 'This offer has no items. Contact the team.',
  'quote_total_is_zero': 'The offer total is zero. Contact the team.',
  'quote_not_accepted': 'This offer is not approved yet.',
  'quote_not_cancellable': 'We cannot cancel this offer right now.',
  'version_not_found': 'This version of the offer does not exist.',
  'version_not_open': 'This version of the offer is not open.',
  'terms_required': 'You need to accept the terms first.',

  // الطلب
  'request_not_found': 'We cannot find this request.',
  'request_already_submitted': 'This request has already been sent.',
  'category_required': 'Pick the request type first.',
  'rooms_required': 'A request needs at least one room.',
  'one_room_per_request':
      'Each request takes one room. Start a new request for the other room.',
  'delivery_photos_required':
      'Delivery needs at least one photo on the delivery stage before it can '
          'be recorded.',
  'category_required_for_room': 'This room needs a category. Pick the category again.',
  'missing_category': 'This room needs a category. Pick the category again.',
  'required_photos_missing':
      'Some required photos are missing. Finish the request photos first.',
  'request_locked':
      'The request is locked after sending. Any change becomes a change '
          'request from the team.',
  'not_signed_in': 'Sign in again so we can continue.',
  'receipt_not_issued': 'The receipt has not been issued yet. Wait a moment and try again.',
  'warranty_months_out_of_range': 'The warranty must be between 6 and 60 months.',
  'work_type_required': 'Pick the work type first.',
  'photo_not_found': 'This photo does not exist.',
  'draft_exists': 'This request already has a draft.',
  'not_draft': 'This request is not a draft.',
  'media_required': 'This message needs a photo or an attachment.',
  'bad_storage_path': 'We cannot upload this file. Try another photo.',

  // الاعتماد والتغييرات
  'change_pending': 'There is already an open change request.',
  'change_already_pending': 'There is already an open change request.',
  'not_waiting_for_customer': 'The request is not waiting for your reply right now.',
  'not_under_review': 'The request is not under review right now.',
  'not_pending_review': 'The request is not waiting for review right now.',
  'already_decided': 'This decision has already been made.',
  'already_resolved': 'This case has already been resolved.',
  'already_recorded': 'This has already been recorded.',
  'already_rated': 'You have already rated this conversation.',
  'verification_already_pending': 'There is already an open verification request.',
  'cannot_cancel_at_this_stage':
      'We cannot cancel the request at this stage. Contact the team.',
  'cannot_reject_at_this_stage': 'We cannot reject at this stage.',
  'contract_not_open': 'The contract is not open for signing right now.',
  'contract_not_found': 'We cannot find the contract.',
  'err_no_contract': 'This order has no contract yet.',
  'err_quote_not_accepted':
      'You need to accept the quote first. The contract is signed after that.',
  'err_payments_missing': 'The team needs to fix this order before it can be signed.',
  'err_stage_limit': 'We cannot move to this stage right now.',

  // الصلاحيات
  'forbidden': 'You are not allowed to do this.',
  'not_allowed': 'You are not allowed to do this.',
  'not_owner': 'This request is not yours.',
  'not_request_owner': 'This request is not yours.',
  'not_your_request': 'This request is not yours.',
  'not_staff': 'This action is for the team only.',
  'not_authenticated': 'You need to sign in again.',
  'forbidden_columns': 'You are not allowed to do this.',

  // حالة عامة
  'not_found': 'This does not exist.',
  'bad_status': 'The status has changed. Open the page again.',
  'bad_transition': 'This step is not available in the current status.',
  'bad_state': 'The status has changed. Open the page again.',
  'bad_action': 'This action is not available right now.',
  'bad_kind': 'Unknown type. Contact the team.',
  'bad_method': 'This payment method is not available.',
  'bad_stage': 'This stage is not known.',
  'bad_path': 'This path is not right.',
  'bad_position': 'This position is not right.',
  'bad_rating': 'The rating must be from 1 to 5.',
  'bad_topic': 'This topic is not available.',
  'bad_decision': 'This decision is not available.',
  'bad_deposit_percent': 'The deposit percentage is not right.',
  'note_required': 'Write a note.',
  'body_required': 'Write a message.',
  'empty_reply': 'Write a reply.',
  'authoriser_and_reason_required': 'A reason and an approval are required.',
  'password_too_short': 'The password is short. Use at least 8 characters.',
  'open_orders': 'This account has open orders.',
  'no_offer': 'This order has no offer yet.',
  'no_manager_review': 'No manager review is needed.',
  'not_closed': 'This is still open.',

  // رسايل إنجليزي جاهزة من الداتابيز (مش أكواد، نصوص كاملة)
  'contract is frozen':
      'The contract is locked after signing. Any change becomes a change '
          'request.',
  'payment not found or already paid':
      'This payment does not exist or has already been paid.',
  'email already registered':
      'This email is already registered. Sign in or use another email.',
  'invalid role': 'This role is not known.',
  'invalid method': 'This payment method is not available.',
  'staff member not found': 'We cannot find this team member.',
  'notifications are read-only except read_at':
      'Notifications are read only. You can mark them as read.',
  'request status changes only through submit-request or staff functions':
      'The request status changes only through the send flow or by the team.',
  'approving colors requires approve_catalog':
      'You are not allowed to approve colours. This action belongs to the '
          'catalogue owner.',
  'changing approval_status requires approve_catalog':
      'You are not allowed to change the approval state. This action belongs '
          'to the catalogue owner.',
  'password must be at least 8 characters':
      'The password is short. Use at least 8 characters.',
  'email, password (min 8) and valid role required':
      'An email, a password of at least 8 characters and a valid role are '
          'required.',
  'forbidden: owner only': 'Only the request owner can do this.',
};

/// رسالة إنجليزية لكل نوع فشل، بنفس ترتيب _defaultMessage في app_failure.dart.
const Map<AppFailureKind, String> kFailureKindMessagesEn =
    <AppFailureKind, String>{
      AppFailureKind.offline:
          'No internet connection. Check your network and try again.',
      AppFailureKind.timeout:
          'The connection is slow and did not answer in time. Try again.',
      AppFailureKind.server:
          'Something went wrong on our side. Try again in a moment.',
      AppFailureKind.auth: 'You need to sign in again so we can continue.',
      AppFailureKind.permission: 'You are not allowed to do this.',
      AppFailureKind.notFound: 'What you are looking for does not exist.',
      AppFailureKind.validation: 'Some details are missing or not right.',
      AppFailureKind.conflict:
          'The status has changed. Open the page again and try.',
      AppFailureKind.unknown: 'Something unexpected went wrong. Try again.',
    };

/// رسايل بيكتبها طبقة الأخطاء نفسها، مش جاية من كود على الخادم.
const String kFailureEnHandshake =
    'The connection is not secure or it dropped. Try another network.';
const String kFailureEnDuplicate = 'This is already registered.';
const String kFailureEnRate =
    'Too many requests in a short time. Wait a bit and try again.';
const String kFailureEnSize = 'The file is too big. Try a smaller photo.';
const String kFailureEnScreenProblem = 'Something went wrong on this screen.';
const String kFailureEnCategoryMissing =
    'This category is not in the catalogue.';
const String kFailureEnRetryLater = 'Try again in a moment.';
