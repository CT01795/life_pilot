import 'model_family_handbook.dart';

const familySections = <FamilySection>[
  FamilySection(0, '封面'),
  FamilySection(1, '家庭基本資料', '記下目前的實際情況；未來希望的安排請分開記錄。'),
  FamilySection(2, '主要照顧者紀錄', '記錄長期實際照顧情形與父母分工。'),
  FamilySection(3, '祖父母互動及界線事件', '依時間順序記下具體事件、原話與孩子的實際反應。'),
  FamilySection(4, '父親親職能力及界線', '以實際發生的照顧事例記錄，不以推測填寫。'),
  FamilySection(5, '孩子的情緒觀察', '只記錄親眼觀察、孩子自發的表達及觀察來源。'),
  FamilySection(6, '孩子專業及學校資料', '只記來源、檔名和保存位置；不匯入原始檔。'),
  FamilySection(7, '居住與主要照顧規劃', '記錄預計居住地的照顧環境及支援措施。'),
  FamilySection(8, '會面交往紀錄及規劃', '希望的安排不是已發生的事實，也不是法律結論。'),
  FamilySection(9, '資料保存總清單', '分開保存原始檔，保留日期與來源，不只挑選有利片段；重要資料至少保留兩份。'),
  FamilySection(10, '家事律師諮詢紀錄'),
];

FamilyField _notes(String id, String label) =>
    FamilyField(id, label, kind: FamilyFieldKind.notes);
FamilyField _date(String id, String label) =>
    FamilyField(id, label, kind: FamilyFieldKind.date);
FamilyFieldGroup _group(String title, List<FamilyField> fields) =>
    FamilyFieldGroup(title, fields);
FamilyFieldGroup _checks(String title, String prefix, List<String> labels) =>
    _group(title, [
      for (var i = 0; i < labels.length; i++)
        FamilyField('$prefix$i', labels[i], kind: FamilyFieldKind.check),
    ]);
FamilyFieldGroup _lines(String title, String prefix, List<String> labels) =>
    _group(title, [
      for (var i = 0; i < labels.length; i++) _notes('$prefix$i', labels[i]),
    ]);
FamilyFieldGroup _source() => _group('來源與保存位置', [
  _date('source_date', '取得日期'),
  const FamilyField('source', '來源／在場者／機構'),
  _notes('location', '原始檔名及保存位置'),
  _notes('other', '其他資料或說明'),
]);

final familyTemplates = List<FamilyTemplate>.unmodifiable([
  FamilyTemplate('cover', 0, '手冊封面', [
    _group('封面', [_date('date', '建立日期'), const FamilyField('author', '紀錄者')]),
  ]),
  FamilyTemplate('household', 1, '家庭成員與目前狀況', [
    for (final (id, role) in [
      ('mother', '母親'),
      ('father', '父親'),
      ('older', '哥哥'),
      ('younger', '妹妹'),
    ])
      _group(role, [
        _date('${id}_birth', '出生年月日'),
        _notes('${id}_details', '照顧情況、生活或支持需求'),
      ]),
    _group('目前家庭狀況', [
      const FamilyField('marriage', '婚姻狀態'),
      const FamilyField('mother_area', '母親預計生活地點（例如新北租房或彰化娘家）'),
      const FamilyField('father_area', '父親目前生活地點'),
      _notes('elders', '祖父母居住地及接觸情況'),
      const FamilyField('caregiver', '目前主要照顧者'),
      _notes('issues', '目前主要爭議與實際情況'),
    ]),
  ]),
  FamilyTemplate('goals', 1, '未來希望的安排', [
    _lines('希望的安排', 'goal', [
      '兩名孩子的穩定照顧',
      '父親與孩子正常相處的機會',
      '父親親自照顧的安排',
      '避免強迫、逼問或不當介入的方式',
      '會面、陪同、過夜與第三人參與',
      '孩子的個別支持需求',
      '其他',
    ]),
  ]),
  FamilyTemplate('weekly', 2, '每週照顧紀錄', [
    _group('週次', [
      _date('week_start', '該週起始日期'),
      const FamilyField('week', '週次（例如 2026 年 12 月第 2 週）'),
    ]),
    for (final (i, day) in ['一', '二', '三', '四', '五', '六', '日'].indexed)
      _lines('星期$day', 'day${i}_', ['上學接送', '課後活動', '學校聯絡', '晚間照顧', '負責人']),
  ]),
  FamilyTemplate('monthly', 2, '每月照顧事項', [
    _group('月份', [const FamilyField('month', '年月')]),
    _lines('照顧事項與事例', 'care', [
      '上下學接送',
      '聯絡簿及親師溝通',
      '學校活動及家長參與',
      '醫療及回診',
      '心理諮商或評估',
      '特殊教育資料',
      '課後運動及才藝',
      '假日活動',
      '生活用品及日常支出',
      '其他',
    ]),
  ]),
  FamilyTemplate('division', 2, '父母實際照顧分工', [
    for (final (i, task) in [
      '平日接送',
      '學校聯繫',
      '醫療照顧',
      '課後活動',
      '假日規劃',
      '睡前照顧',
      '情緒安撫',
      '特殊需求處理',
    ].indexed)
      _lines(task, 'task${i}_', ['母親實際參與', '父親實際參與']),
    _group('備註', [_notes('notes', '備註')]),
  ]),
  FamilyTemplate('grandparents', 3, '祖父母互動事件', [
    _group('事件資料', [
      const FamilyField('number', '事件編號'),
      _date('date', '發生日期'),
      const FamilyField('place', '地點'),
      const FamilyField('people', '在場人員'),
      _notes('timeline', '事件經過（依時間順序）'),
      _notes('quotes', '祖父母實際言語及行為（盡量記原話）'),
    ]),
    _checks('孩子的反應（實際觀察到才勾選）', 'reaction', [
      '沉默',
      '低頭',
      '身體僵硬',
      '不願回答',
      '想離開',
      '哭泣',
      '發脾氣',
      '明確拒絕',
    ]),
    _group('當時及事後', [
      _notes('observations', '其他反應或實際觀察'),
      _notes('mother', '母親如何處理'),
      _notes('father', '父親如何處理'),
      _notes('elders', '母親制止後長輩的反應'),
      _notes('after', '回家後孩子的狀況'),
    ]),
    _checks('可佐證資料', 'evidence', [
      'LINE 訊息',
      '照片',
      '合法取得的錄音或錄影',
      '其他在場者',
      '學校或專業人員觀察',
    ]),
    _source(),
  ]),
  FamilyTemplate('father_boundary', 4, '父親要求孩子配合長輩', [
    _group('實際事件', [
      _date('date', '發生日期'),
      _notes('timeline', '事件經過'),
      _notes('quotes', '父親實際說了什麼'),
      _notes('reaction', '孩子反應'),
      _notes('followup', '父親後續處理'),
    ]),
  ]),
  FamilyTemplate('father_conflict', 4, '父親在孩子面前指責母親', [
    _group('實際事件', [
      _date('date', '發生日期'),
      _notes('timeline', '事件經過'),
      _notes('quotes', '父親實際言語'),
      const FamilyField('present', '孩子是否在場'),
      _notes('after', '孩子事後反應'),
    ]),
  ]),
  FamilyTemplate('father_care', 4, '父親獨立照顧的事例', [
    _lines('實際情況及事例', 'item', [
      '準備餐點',
      '洗澡及生活照顧',
      '睡前照顧',
      '情緒安撫',
      'ADHD 相關需求',
      '哥哥情緒過載處理',
      '妹妹日常照顧',
      '緊急醫療處理',
      '拒絕不當的長輩介入',
    ]),
  ]),
  FamilyTemplate('older_emotions', 5, '哥哥：會面前、中、後的觀察', [
    _group('基本資料', [_date('date', '觀察日期'), _notes('support', '個別支持需求（可選）')]),
    _lines('會面前', 'before', ['是否知道將見祖父母', '抗拒或情緒變化', '孩子自發說出的話']),
    _lines('會面中', 'during', ['安靜或僵硬', '不敢表達或想離開', '是否受到強迫或持續追問']),
    _lines('會面後', 'after', [
      '哭泣或發脾氣',
      '是否拒絕溝通',
      '睡眠與隔日上學',
      '恢復平常狀態所需時間',
      '其他客觀觀察',
    ]),
  ]),
  FamilyTemplate('younger_emotions', 5, '妹妹：情緒與適應觀察', [
    _group('基本資料', [_date('date', '觀察日期')]),
    _lines('實際觀察', 'observation', [
      '是否知道將見祖父母',
      '抗拒、害怕或黏人',
      '是否看到父母爭吵',
      '情緒變化',
      '睡眠或日常生活受到的影響',
      '其他客觀觀察',
    ]),
  ]),
  FamilyTemplate('school_professional', 6, '專業及學校資料', [
    _checks('哥哥', 'older', [
      '亞斯相關診斷',
      'ADHD 診斷',
      '醫師診療紀錄',
      '心理評估',
      '心理師觀察',
      '學校輔導',
      '個別化教育計畫',
      '老師對情緒及行為的觀察',
      '特殊教育資料',
    ]),
    _checks('妹妹', 'younger', ['幼兒園老師觀察', '情緒及適應紀錄', '醫療資料']),
    _source(),
  ]),
  FamilyTemplate('living_plan', 7, '新北租房或彰化生活規劃', [
    _lines('居住環境', 'home', ['預計居住地', '固定房間', '各自的睡眠空間', '固定作息', '安全活動空間']),
    _lines('教育安排', 'school', ['哥哥預計就讀學校', '妹妹預計就讀學校', '特殊教育與輔導資源']),
    _lines('醫療安排', 'medical', ['目前醫療院所', '未來醫療及心理支持']),
    _lines('工作及經濟', 'money', ['工作狀況', '每月收入', '每月家庭支出', '教育及醫療預算']),
    _lines('支援系統', 'support', ['外公外婆支援', '其他可信任照顧者', '緊急照顧安排']),
  ]),
  FamilyTemplate('visitation_plan', 8, '希望的會面方式', [
    _checks('希望討論的方式（不是已定案）', 'proposal', [
      '父親到母親所在地或指定地點會面',
      '父親親自陪伴',
      '不任意交由祖父母照顧',
      '不安排祖父母參與',
      '討論在母親住處過夜、不帶走過夜',
      '尊重孩子的身心狀況',
    ]),
    _group('補充', [_notes('other', '其他安排或備註')]),
  ]),
  FamilyTemplate('visitation_trip', 8, '父親帶孩子外出的實際安排', [
    _group('日期', [_date('date', '發生日期')]),
    _lines('實際安排', 'trip', [
      '出發地',
      '目的地',
      '實際陪伴者',
      '是否前往祖父母住處',
      '是否由祖父母照顧',
      '孩子反應',
      '其他紀錄',
    ]),
  ]),
  FamilyTemplate('visitation_followup', 8, '每次會面後追蹤', [
    _group('日期', [_date('date', '會面日期')]),
    _lines('追蹤項目', 'visit', [
      '會面時間',
      '會面地點',
      '實際照顧者',
      '祖父母是否介入',
      '當下反應',
      '回家後情緒',
      '是否影響生活作息',
      '是否需要調整安排',
    ]),
  ]),
  FamilyTemplate('evidence', 9, '資料保存與來源', [
    _checks('電子資料', 'digital', [
      'LINE 完整對話',
      '簡訊',
      '電子郵件',
      '合法取得的錄音',
      '合法取得的照片及影片',
      '原始檔及日期資訊',
    ]),
    _checks('照顧資料', 'care', ['接送', '學校聯絡', '醫療', '活動報名及繳費', '日常支出', '假日照顧']),
    _checks('專業資料', 'professional', [
      '診斷證明',
      '心理評估',
      '學校輔導',
      '老師觀察',
      '社工或專業人員報告',
    ]),
    _source(),
    _group('備份與保存', [
      _notes('backup', '備份位置與原始資料日期'),
      _notes('facts', '資料內容與待釐清事項（與推測分開）'),
    ]),
  ]),
  FamilyTemplate('consultation', 10, '家事律師諮詢', [
    _group('諮詢資料', [
      _date('date', '諮詢日期'),
      const FamilyField('lawyer', '律師姓名'),
    ]),
    _checks('想詢問的問題', 'question', [
      '主要照顧者及親權',
      '新北或彰化生活安排',
      '會面地點',
      '過夜方式',
      '祖父母參與',
      '是否可轉交第三人照顧',
      '家事調查官或社工訪視',
      '是否需要暫時處分',
      '孩子如何適當表達意見',
    ]),
    _group('諮詢結果', [
      _notes('other', '其他問題'),
      _notes('advice', '律師建議'),
      _notes('todo', '後續待辦'),
    ]),
  ]),
]);

final familyTemplatesById = Map<String, FamilyTemplate>.unmodifiable({
  for (final template in familyTemplates) template.id: template,
});
