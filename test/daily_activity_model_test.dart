import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/models/daily_activity/activity_group_model.dart';
import 'package:quran_app/models/daily_activity/daily_activity_model.dart';
import 'package:quran_app/screen/daily_activity/daily_activity_controller.dart';

void main() {
  test('parses a personal day and derives the counts from the items', () {
    final day = DailyActivityDay.fromJson({
      'date': '2026-11-16',
      'group': null,
      'activities': [
        {'id': 1, 'title': 'Tilawah', 'icon': 'tilawah', 'checked': true},
        {'id': 2, 'title': 'Dzikir pagi', 'icon': null, 'checked': false},
      ],
      'total_count': 2,
      'week': [
        {'date': '2026-11-15', 'checked': 2, 'total': 2},
        {'date': '2026-11-16', 'checked': 1, 'total': 2},
      ],
    });

    expect(day.groupId, isNull);
    expect(day.canManage, isTrue);
    expect(day.checkedCount, 1);
    day.activities[1].checked = true;
    expect(day.checkedCount, 2);
    expect(day.week[0].isComplete, isTrue);
    expect(day.week[1].isComplete, isFalse);
    expect(day.members, isEmpty);
  });

  test('only the group owner can manage a group list', () {
    Map<String, dynamic> json(bool owner) => {
      'date': '2026-11-16',
      'group': {'id': 7, 'name': 'Ngaji', 'is_owner': owner},
      'activities': [],
      'total_count': 0,
      'week': [],
      'members': [
        {'user_id': 1, 'name': 'Ani', 'profile_picture': null, 'checked': 3},
      ],
    };

    expect(DailyActivityDay.fromJson(json(true)).canManage, isTrue);
    final member = DailyActivityDay.fromJson(json(false));
    expect(member.canManage, isFalse);
    expect(member.groupId, 7);
    expect(member.members.single.checked, 3);
  });

  test('an empty day is never "complete"', () {
    expect(
      const DailyActivityWeekDay(
        date: '2026-11-16',
        checked: 0,
        total: 0,
      ).isComplete,
      isFalse,
    );
  });

  test('parses an activity group with its members', () {
    final detail = ActivityGroupDetail.fromJson({
      'id': 3,
      'name': 'Keluarga',
      'code': 'AB12CD',
      'member_count': 2,
      'is_owner': false,
      'members': [
        {
          'user_id': 1,
          'name': 'Ani',
          'profile_picture': null,
          'is_owner': true,
        },
        {
          'user_id': 2,
          'name': 'Budi',
          'profile_picture': 'x.png',
          'is_owner': false,
        },
      ],
    });

    expect(detail.group.code, 'AB12CD');
    expect(detail.group.isOwner, isFalse);
    expect(detail.members.map((m) => m.name), ['Ani', 'Budi']);
    expect(detail.members.first.isOwner, isTrue);
  });

  test(
    'parses XP of activities and members, defaulting to 0 for old servers',
    () {
      final day = DailyActivityDay.fromJson({
        'date': '2026-12-21',
        'group': {'id': 1, 'name': 'Keluarga', 'is_owner': true},
        'activities': [
          {'id': 1, 'title': 'Tilawah', 'xp': 25, 'checked': true},
          {'id': 2, 'title': 'Dhuha', 'checked': false},
        ],
        'total_count': 2,
        'week': [],
        'members': [
          {'user_id': 1, 'name': 'Ani', 'checked': 1, 'xp': 25},
          {'user_id': 2, 'name': 'Budi', 'checked': 0},
        ],
      });
      expect(day.activities.map((a) => a.xp), [25, 0]);
      expect(day.members.map((m) => m.xp), [25, 0]);

      final detail = ActivityGroupDetail.fromJson({
        'id': 1,
        'name': 'Keluarga',
        'code': 'AB12CD',
        'member_count': 2,
        'is_owner': true,
        'members': [
          {'user_id': 1, 'name': 'Ani', 'is_owner': true, 'xp': 120},
          {'user_id': 2, 'name': 'Budi', 'is_owner': false},
        ],
      });
      expect(detail.members.map((m) => m.xp), [120, 0]);
    },
  );

  test('derives the items a member has not done from checked_ids', () {
    final items = [
      DailyActivityItem(id: 1, title: 'Tilawah'),
      DailyActivityItem(id: 2, title: 'Dhuha'),
      DailyActivityItem(id: 3, title: 'Dzikir'),
    ];
    final member = DailyActivityMember.fromJson({
      'user_id': 1,
      'name': 'Ani',
      'checked': 1,
      'checked_ids': [2],
    });
    expect(member.pendingIn(items)!.map((a) => a.id), [1, 3]);

    // An older server sends no ids: unknown, not "everything is open".
    final legacy = DailyActivityMember.fromJson({
      'user_id': 2,
      'name': 'Budi',
      'checked': 1,
    });
    expect(legacy.pendingIn(items), isNull);
  });

  test(
    'parses the reminder switch of a group, off when the server omits it',
    () {
      ActivityGroup group(Map<String, dynamic> extra) =>
          ActivityGroup.fromJson({
            'id': 1,
            'name': 'Keluarga',
            'code': 'AB12CD',
            'member_count': 2,
            'is_owner': true,
            ...extra,
          });

      expect(group({'reminder_enabled': true}).reminderEnabled, isTrue);
      expect(group({'reminder_enabled': false}).reminderEnabled, isFalse);
      expect(group({}).reminderEnabled, isFalse);
    },
  );

  test('reads the group to open from route arguments or a notification link', () {
    // Notification link: /daily_activity?group_id=5 arrives as a map of strings.
    expect(DailyActivityController.initialGroupId({'group_id': '5'}), 5);
    expect(DailyActivityController.initialGroupId({'group_id': 7}), 7);
    expect(DailyActivityController.initialGroupId(null), isNull);
    expect(DailyActivityController.initialGroupId(<String, String>{}), isNull);
    expect(DailyActivityController.initialGroupId({'group_id': 'abc'}), isNull);
    expect(DailyActivityController.initialGroupId({'group_id': '0'}), isNull);
    expect(DailyActivityController.initialGroupId(42), isNull);
  });
}
