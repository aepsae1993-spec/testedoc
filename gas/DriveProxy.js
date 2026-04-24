// =============================================
// Google Apps Script — Drive Bridge
// ไฟล์นี้ deploy เป็น Web App ใน Google Apps Script
// ให้ Next.js ใช้อัปโหลด/ดึงไฟล์บน Google Drive
//
// วิธี deploy:
//   1. เปิด script.google.com → New project
//   2. วางโค้ดนี้ แทนที่โค้ดเดิมทั้งหมด
//   3. Project Settings → ตั้ง Script Properties:
//      SECRET_KEY = (ค่าเดียวกับ GAS_SECRET_KEY ใน .env)
//      DRIVE_FOLDER_ID = (ID ของ folder ที่จะเก็บไฟล์)
//   4. Deploy → New deployment → Web App
//      Execute as: Me | Who has access: Anyone
//   5. Copy URL ไปใส่ใน GAS_DRIVE_UPLOAD_URL ใน .env
// =============================================

var SCRIPT_PROPS = PropertiesService.getScriptProperties();

function doPost(e) {
  try {
    var body = JSON.parse(e.postData.contents);

    // ตรวจ secret
    var secret = SCRIPT_PROPS.getProperty('SECRET_KEY');
    if (body.secret !== secret) {
      return jsonResponse({ success: false, message: 'Unauthorized' });
    }

    var action = body.action;

    if (action === 'uploadFile') {
      return handleUpload(body);
    }

    if (action === 'getFileBase64') {
      return handleGetBase64(body);
    }

    return jsonResponse({ success: false, message: 'Unknown action: ' + action });

  } catch (err) {
    return jsonResponse({ success: false, message: err.toString() });
  }
}

// =============================================
// อัปโหลดไฟล์ขึ้น Google Drive
// =============================================
function handleUpload(body) {
  var folderId = SCRIPT_PROPS.getProperty('DRIVE_FOLDER_ID');
  var folder = DriveApp.getFolderById(folderId);

  var mimeType = body.mimeType || 'application/pdf';
  var fileName = body.fileName || ('upload_' + new Date().getTime());
  var fileData = body.fileData; // base64 string

  var blob = Utilities.newBlob(
    Utilities.base64Decode(fileData),
    mimeType,
    fileName
  );

  var file = folder.createFile(blob);
  file.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);

  return jsonResponse({
    success: true,
    fileId: file.getId(),
    fileUrl: file.getUrl(),
    fileName: file.getName()
  });
}

// =============================================
// ดึงไฟล์จาก Drive URL แล้วแปลงเป็น Base64
// =============================================
function handleGetBase64(body) {
  var fileUrl = body.fileUrl;
  if (!fileUrl) return jsonResponse({ success: false, message: 'No fileUrl provided' });

  // ดึง File ID จาก URL
  var match = fileUrl.match(/[-\w]{25,}/);
  if (!match) return jsonResponse({ success: false, message: 'Cannot extract file ID from URL' });
  
  var fileId = match[0];
  var file = DriveApp.getFileById(fileId);
  var blob = file.getBlob();
  var base64 = Utilities.base64Encode(blob.getBytes());

  return jsonResponse({ success: true, base64: base64 });
}

// =============================================
// Helper: สร้าง JSON response
// =============================================
function jsonResponse(obj) {
  return ContentService
    .createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}

// =============================================
// Test function (รัน manually ใน GAS editor)
// =============================================
function testUpload() {
  var props = PropertiesService.getScriptProperties();
  Logger.log('SECRET_KEY: ' + props.getProperty('SECRET_KEY'));
  Logger.log('DRIVE_FOLDER_ID: ' + props.getProperty('DRIVE_FOLDER_ID'));
  Logger.log('✅ Properties OK');
}
