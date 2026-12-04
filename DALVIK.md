# DALVIK.md — расхождения iOS / Android Views

Места, где порт на UIKit сделан **по-iOS-ному**, а не 1:1 с Android Views.
Контракты (VirtualLink, джейлы, sData, протокол) сохранены.

## Layout

| Android | iOS |
|---------|-----|
| `LayoutParams(MATCH_PARENT, WRAP_CONTENT)` + `addView` | Auto Layout (NSLayoutConstraint) |
| `LinearLayout` | `UIStackView` |
| `ScrollView` + `addView(col)` | `UIScrollView` + contentLayoutGuide |
| `dp(v)` через density | `Dp.dp(v) = CGFloat(v)` (points уже density-independent) |

**Почему:** Auto Layout — стандарт iOS. Ручной measure/layout как на Android не нужен и ломается при ротации/Dynamic Type.

## Жизненный цикл

| Android | iOS |
|---------|-----|
| `Activity.onCreate` / `onStop` / `onDestroy` | `viewDidAppear` / `viewWillDisappear` / `viewDidDisappear` |
| `App.saveAll()` в `onStop` | `applicationDidEnterBackground` + `viewWillDisappear` |
| `JailRuntime.onActivityCreate` | `JailRuntime.onViewControllerAppear` |

**Почему:** UIViewController живёт дольше Activity. Двойное сохранение (background + disappear) надёжнее.

## Назад

| Android | iOS |
|---------|-----|
| `onBackPressed` → `Dialogs.back()` → `link.back()` → `finish` | interactive pop gesture + `navigationItem` back + `link.back()` |

**Почему:** iOS-пользователи ожидают жест свайпа. Перехватываем через `navigationController` / кастомный back.

## Subtitle (адрес джейла)

| Android | iOS |
|---------|-----|
| ActionBar `setSubtitle` | `navigationItem.prompt` |

**Почему:** на iOS нет ActionBar. `prompt` — ближайший системный аналог.

## Кнопки / системный вид

| Android | iOS |
|---------|-----|
| `Theme.DeviceDefault`, `barButton` | `UIButton(type: .system)`, system fonts |

**Почему:** философия «антидизайн» + системный вид платформы.

## Radio / CheckBox в Poll

| Android | iOS |
|---------|-----|
| `RadioGroup` + `RadioButton` / `CheckBox` | `UIButton` с `.system` + ручной selected state, либо `UISwitch`/`UIButton` toggle |

**Почему:** UIKit не имеет RadioGroup. Делаем через обычные кнопки + состояние (выбран/не выбран). Визуально близко, контракт маски голоса тот же.

## ImageView

| Android | iOS |
|---------|-----|
| `ImageView` + `setImageBitmap` | `UIImageView` + `image` |
| `ScaleType.CENTER_CROP` | `contentMode = .scaleAspectFill` + `clipsToBounds` |

## Dialogs

| Android | iOS |
|---------|-----|
| `android.app.Dialog` | `UIAlertController` |

**Почему:** стандарт iOS.

## Клавиатура / safe area

Shell привязан к `safeAreaLayoutGuide`. Страницы внутри `helperMain` получают корректную область автоматически.

## Что НЕ меняем

- VirtualLink API и поведение истории
- Индексы и значения `AppState.sData`
- Формат ответа сервера и разбор inline
- Контракт страниц: `pageX(jId)`, `J.helperMain`, `J.link.set`, `J.setScroller`
- Персистентность джейлов (ключи Prefs те же)
- Протокол V133

Если появится новое расхождение — добавляй сюда.

## Catalina / старые Xcode (патч 2026-12)

| Было | Стало |
|------|--------|
| `@main` | `@UIApplicationMain` |
| `UIButton.addAction(UIAction…)` (iOS 14+) | `UIControl.onTap { }` через `ControlTap` + associated object |
| Deployment iOS 15 | **iOS 13.0** (Catalina + Xcode 12) |
| `.toggle()` на Bool | `= !value` где нужно |

CryptoKit остаётся (iOS 13+). Язык — без post-5.0 фич в критичных местах; собирается современным Swift 5.x.

Чистый Swift 4.1 + Xcode 9 по-прежнему нецелевой: нет SDK/CryptoKit.

## Xcode 9.4 / iOS 11 (патч)

| Было | Стало |
|------|--------|
| CryptoKit | CommonCrypto + Bridging-Header |
| UIImage(systemName:) | цветной UIView-заглушка |
| secondaryLabel / system* colors | Theme.* |
| firstIndex(of:) | index(of:) |
| Deployment 13/15 | **iOS 11.0** |

contentLayoutGuide / safeAreaLayoutGuide — iOS 11+, ок.
