-- Service Enquiry chat (/enquiry/chat): every enquiry's conversation starts with the customer's enquiry message.
-- Enquiries made in the app already have it (saved with the enquiry). Enquiries from the website / admin panel, or
-- made before the chat existed, have no chat messages, so their chat would open empty. This adds them once:
--   1. the customer's enquiry text, as the first message (at the time the enquiry was received)
--   2. a reply saved on the enquiry outside the chat (admin panel), as the salon's message (at its reply date)
-- Only salon enquiries (inquiry_type 'Salon Enquiry'); general website contact enquiries have no chat.
-- Both are history, so they are marked read (no sudden unread badges). Safe to run again: it only adds what is missing.

-- 1. The customer's enquiry, for enquiries without any chat message
INSERT INTO `wl_enquiry_messages` (`enquiry_id`, `sender_type`, `sender_id`, `message`, `is_read`, `read_date`, `message_added_date`)
SELECT e.id, 'customer', e.customer_id, e.message, '1', e.receive_date, e.receive_date
FROM `wl_enquiries` e
WHERE e.inquiry_type = 'Salon Enquiry'
  AND TRIM(COALESCE(e.message, '')) <> ''
  AND NOT EXISTS (SELECT 1 FROM `wl_enquiry_messages` m WHERE m.enquiry_id = e.id)
ORDER BY e.id;

-- 2. A saved reply that isn't in the chat yet (no salon message in the conversation)
INSERT INTO `wl_enquiry_messages` (`enquiry_id`, `sender_type`, `sender_id`, `message`, `is_read`, `read_date`, `message_added_date`)
SELECT e.id, 'salon', COALESCE(e.entity_id, 0), e.reply_message, '1', e.reply_date, e.reply_date
FROM `wl_enquiries` e
WHERE e.inquiry_type = 'Salon Enquiry'
  AND TRIM(COALESCE(e.reply_message, '')) <> ''
  AND e.reply_date IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM `wl_enquiry_messages` m WHERE m.enquiry_id = e.id AND m.sender_type = 'salon')
ORDER BY e.id;

-- The chat list sorts by the latest message
UPDATE `wl_enquiries` e
SET e.last_message_date = (SELECT MAX(m.message_added_date) FROM `wl_enquiry_messages` m WHERE m.enquiry_id = e.id)
WHERE e.inquiry_type = 'Salon Enquiry'
  AND e.last_message_date IS NULL
  AND EXISTS (SELECT 1 FROM `wl_enquiry_messages` m WHERE m.enquiry_id = e.id);
