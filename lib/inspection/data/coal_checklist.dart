import 'package:flutter/material.dart';

import '../models/inspection_models.dart';

ChecklistItemDef _i(String id, String title, [String? hint]) =>
    ChecklistItemDef(id: id, title: title, hint: hint);

List<ChecklistCategoryDef> _trailerCategories({
  required String idPrefix,
  required ChecklistSection section,
  required String titlePrefix,
}) {
  final p = idPrefix;
  // Matches «ЧИРГҮҮЛ ХҮЛЭЭЛЦЭХ АКТ / TRAILER HAND OVER FORM 2026»
  return [
    ChecklistCategoryDef(
      id: '${p}_power',
      title: '$titlePrefix · 1. Хүч дамжуулах анги',
      subtitle: 'Б. Чиргүүлийн эд ангийн чанар байдал',
      icon: Icons.settings_suggest_rounded,
      section: section,
      items: [
        _i('${p}_jack', 'Чиргүүл дмократ'),
        _i('${p}_dolly', 'Дольний эмээл'),
        _i('${p}_pin_lock', 'Пальц, түгжээ'),
        _i('${p}_swing_pin', 'Дүүжин палец'),
        _i('${p}_mirror_leaf', 'Толь/лист'),
      ],
    ),
    ChecklistCategoryDef(
      id: '${p}_running',
      title: '$titlePrefix · 3. Явах анги',
      subtitle: 'Б. Чиргүүлийн эд ангийн чанар байдал',
      icon: Icons.trip_origin_rounded,
      section: section,
      items: [
        _i('${p}_axle_f', 'Урд тэнхлэг'),
        _i('${p}_axle_m', 'Дунд тэнхлэг'),
        _i('${p}_axle_r', 'Хойд тэнхлэг'),
        _i('${p}_spring', 'Нумнууд /урд, хойд/'),
        _i('${p}_shock', 'Сорочигнууд'),
        _i('${p}_rocker', 'Тонголзуур'),
        _i('${p}_tie', 'Татуурга'),
        _i('${p}_container', 'Контейнер, түгжээ'),
        _i('${p}_tire', 'Дугуй'),
        _i('${p}_spare', 'Запас дугуй'),
      ],
    ),
    ChecklistCategoryDef(
      id: '${p}_elec',
      title: '$titlePrefix · 4. Цахилгаан тоноглол',
      subtitle: 'Б. Чиргүүлийн эд ангийн чанар байдал',
      icon: Icons.electrical_services_rounded,
      section: section,
      items: [
        _i('${p}_wire', 'Цахилгааны холбоос /утас/'),
        _i('${p}_side_light', 'Хажуугийн гэрэл'),
        _i('${p}_rear_light', 'Арын гэрэл'),
        _i('${p}_light_wire', 'Гэрлийн утаснууд'),
      ],
    ),
    ChecklistCategoryDef(
      id: '${p}_brake',
      title: '$titlePrefix · 8. Тормозны систем',
      subtitle: 'Б. Чиргүүлийн эд ангийн чанар байдал',
      icon: Icons.speed_rounded,
      section: section,
      items: [
        _i('${p}_coil_hose', 'Буржгар шланг'),
        _i('${p}_sys_hose', 'Системийн шланг'),
        _i('${p}_membrane', 'Мембран'),
        _i('${p}_brake_pad', 'Накладкууд /Урд, дунд, хойд/'),
        _i('${p}_wheels', 'Дугуйнууд'),
        _i('${p}_brake_other', 'Бусад'),
      ],
    ),
    ChecklistCategoryDef(
      id: '${p}_acc',
      title: '$titlePrefix · В. Дагалдах хэрэгслүүд',
      subtitle: 'Б. Чиргүүлийн эд ангийн чанар байдал',
      icon: Icons.handyman_rounded,
      section: section,
      items: [
        _i('${p}_reg', 'ТХГэрчилгээ'),
        _i('${p}_cover', 'Бүтээлэг'),
        _i('${p}_jack_handle', 'Домкратны манюль'),
        _i('${p}_chock', 'Ивүүр'),
      ],
    ),
  ];
}

/// Excel-style автомашин + 2 чиргүүл хүлээлцэх чеклист.
List<ChecklistCategoryDef> coalLogisticsChecklist([
  Map<String, String> referenceImages = const {},
  Map<String, String> referenceComments = const {},
]) {
  final base = <ChecklistCategoryDef>[
    // ── Б. Автомашины эд ангийн чанар байдал (paper form) ─────────────
    ChecklistCategoryDef(
      id: 'v_engine',
      title: '1. Хөдөлгүүр',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.precision_manufacturing_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_eng_pressure', 'Маслын даралт'),
        _i('v_eng_leak', 'Тос гоожилт'),
        _i('v_eng_level', 'Тосны түвшин'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_trans',
      title: '2. Хүч дамжуулах анги',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.settings_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_tr_clutch', 'Авцуулах холбоо'),
        _i('v_tr_gearbox', 'Хурдны хайрцаг'),
        _i('v_tr_shaft', 'Кардан гол'),
        _i('v_tr_diff', 'Редуктор /дунд, хойд/'),
        _i('v_tr_oil', 'Тосны түвшин'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_chassis',
      title: '3. Явах анги',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.trip_origin_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_ch_balancer', 'Балансер'),
        _i('v_ch_saddle', 'Эмээл'),
        _i('v_ch_rod', 'Штангель'),
        _i('v_ch_spring', 'Нум /урд, хойд/'),
        _i('v_ch_axle', 'Тэнхлэг /урд, дунд, хойд/'),
        _i('v_ch_shock', 'Амортизатор'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_elec',
      title: '4. Цахилгаан тоноглол',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.bolt_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_el_alt', 'Генератор'),
        _i('v_el_batt', 'Аккумлятор'),
        _i('v_el_starter', 'Стартер'),
        _i('v_el_dash', 'Хянах самбар'),
        _i('v_el_wire', 'Цахилгааны утаснууд'),
        _i('v_el_heater', 'Халуун тогоо, кабин халаагч'),
        _i('v_el_horn', 'Сигнал /цахилгаан, хийн/'),
        _i('v_el_radio', 'Хөгжим'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_cool',
      title: '5. Хөргөлтийн систем',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.ac_unit_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_co_rad', 'Радиатор, илүүдлийн сав'),
        _i('v_co_pump', 'Усны насос'),
        _i('v_co_level', 'Хөргөлтийн түвшин, tº'),
        _i('v_co_other', 'Бусад'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_fuel',
      title: '6. Тэжээлийн систем',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.local_gas_station_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_fu_tank', 'Шатахууны бак'),
        _i('v_fu_turbo', 'Турбин, радиатор'),
        _i('v_fu_pump', 'Аппаратур'),
        _i('v_fu_primer', 'Хөөх помп'),
        _i('v_fu_inj', 'Форсунк'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_steer',
      title: '7. Рулийн механизм',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.drive_eta_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_st_gear', 'Рулийн аппарат'),
        _i('v_st_pump', 'Гидро насос'),
        _i('v_st_rod', 'Дагуу тяга, хөндлөн тяга'),
        _i('v_st_knuckle', 'Цапнууд'),
        _i('v_st_fluid', 'Шингэний түвшин'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_brake',
      title: '8. Тормозны систем',
      subtitle: 'Б. Эд ангийн чанар байдал',
      icon: Icons.speed_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_br_comp', 'Автомат/компрессор'),
        _i('v_br_pad', 'Накладка /урд, хойд/'),
        _i('v_br_dist', 'Тормоз хий хувиарлагч'),
        _i('v_br_diaphragm', 'Мембрам'),
        _i('v_br_unit', 'Тормозны аппарат'),
        _i('v_br_fluid', 'Шингэний түвшин'),
      ],
    ),
    // ── В. Гадаад өнгө, үзэмж · Г. Дагалдах хэрэгслүүд ────────────────
    ChecklistCategoryDef(
      id: 'v_exterior',
      title: 'В. Автомашины гадаад өнгө, үзэмж',
      subtitle: 'Дугуй, шил, хаалга, бариул, цоож, гэрэл, толь',
      icon: Icons.visibility_rounded,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_ex_tire', 'Дугуй /запас тэмдэглэх/'),
        _i('v_ex_glass', 'Салхины шил'),
        _i('v_ex_door_rl', 'Хаалга, шил /баруун, зүүн/'),
        _i('v_ex_door_l', 'Хаалга /Зүүн, шил/'),
        _i('v_ex_handle_lock', 'Хаалганы бариул, хаалганы цоож'),
        _i('v_ex_mud', 'Шаврын хаалтууд'),
        _i('v_ex_light', 'Гэрэл, дохио'),
        _i('v_ex_mirror', 'Толь /баруун, зүүн/хажуу'),
      ],
    ),
    ChecklistCategoryDef(
      id: 'v_accessories',
      title: 'Г. Дагалдах хэрэгслүүд',
      subtitle: 'Баримт, түлхүүр, аюулгүй байдал, багаж',
      icon: Icons.inventory_2_outlined,
      section: ChecklistSection.vehicle,
      items: [
        _i('v_ac_reg', 'ТХГэрчилгээ'),
        _i('v_ac_keys', 'Асаалтын түлхүүр'),
        _i('v_ac_ins', 'Даатгалын бичиг'),
        _i('v_ac_exchange', 'Биржийн бичиг'),
        _i('v_ac_aid', 'Эмийн сан'),
        _i('v_ac_fire', 'Галын хор'),
        _i('v_ac_triangle', 'Ослын зогсолтын тэмдэг'),
        _i('v_ac_tools', 'Түлхүүр багаж'),
        _i('v_ac_chock', 'Дугуйн торзов'),
        _i('v_ac_jack', 'Домкрат'),
      ],
    ),

    // ── Чиргүүл 1 / 2 ──────────────────────────────────────────────────
    ..._trailerCategories(
      idPrefix: 't1',
      section: ChecklistSection.trailer1,
      titlePrefix: 'Чиргүүл 1',
    ),
    ..._trailerCategories(
      idPrefix: 't2',
      section: ChecklistSection.trailer2,
      titlePrefix: 'Чиргүүл 2',
    ),
  ];

  if (referenceImages.isEmpty && referenceComments.isEmpty) return base;

  return base
      .map(
        (category) => ChecklistCategoryDef(
          id: category.id,
          title: category.title,
          subtitle: category.subtitle,
          icon: category.icon,
          section: category.section,
          items:
              category.items
                  .map(
                    (item) => ChecklistItemDef(
                      id: item.id,
                      title: item.title,
                      hint: item.hint,
                      referenceImageUrl: referenceImages[item.id],
                      referenceComment: referenceComments[item.id],
                    ),
                  )
                  .toList(),
        ),
      )
      .toList();
}

/// Only include trailer sections when that trailer plate was entered.
List<ChecklistCategoryDef> activeChecklistFor(
  InspectionSession session, [
  Map<String, String> referenceImages = const {},
  Map<String, String> referenceComments = const {},
]) {
  return coalLogisticsChecklist(referenceImages, referenceComments).where((c) {
    if (c.section == ChecklistSection.trailer1 &&
        session.trailer1Plate.trim().isEmpty) {
      return false;
    }
    if (c.section == ChecklistSection.trailer2 &&
        session.trailer2Plate.trim().isEmpty) {
      return false;
    }
    return true;
  }).toList();
}

/// Түгээмэл нүүрс тээврийн чиглэлүүд.
const List<String> coalRoutes = [
  'Тавантолгой → Гашуунсухайт',
  'Тавантолгой → Ганцмод',
  'Нарийнсухайт → Шивээхүрэн',
  'Багануур → УБ / үйлдвэр',
  'Овоот → экспортын гарц',
  'Бусад / дотоод шилжүүлэг',
];
