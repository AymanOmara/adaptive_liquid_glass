/// iOS 26 Liquid Glass for Flutter with Material 3 counterparts on Android.
///
/// ```dart
/// import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
///
/// const Text('Hello').glassEffect(padding: const EdgeInsets.all(12));
/// ```
///
/// Start with [LiquidGlass] (or the [GlassEffect.glassEffect] shorthand),
/// group neighbours with [GlassGroup], and pick the material with [Glass]
/// and the outline with [GlassShape]. [GlassTabBar] is iOS 26's floating
/// tab bar, built from them. [AdaptiveLiquidGlass.initialize] optionally
/// preloads the shaders in `main()`.
library;

// GlassRangeSlider.values is a RangeValues; re-exported so callers need
// no material import.
export 'package:material_ui/material_ui.dart' show RangeValues;

export 'src/action_sheet/show_glass_action_sheet.dart';
export 'src/activity_indicator/glass_activity_indicator.dart';
export 'src/adaptive/glass_adaptive.dart';
export 'src/adaptive_liquid_glass_setup.dart';
export 'src/badge/glass_badge.dart';
export 'src/button/glass_button.dart';
export 'src/button/glass_button_role.dart';
export 'src/button/glass_button_shape.dart';
export 'src/button/glass_button_style.dart';
export 'src/button/glass_control_size.dart';
export 'src/button/glass_control_size_scope.dart';
export 'src/button/glass_floating_action_button.dart';
export 'src/chip/glass_chip.dart';
export 'src/color_picker/glass_color_picker.dart';
export 'src/context_menu/glass_context_menu.dart';
export 'src/control_group/glass_control_group.dart';
export 'src/controls/glass_range_slider.dart';
export 'src/controls/glass_segment.dart';
export 'src/controls/glass_segmented_control.dart';
export 'src/controls/glass_slider.dart';
export 'src/controls/glass_toggle.dart';
export 'src/core/glass.dart' hide pressableGlass;
export 'src/core/glass_effective_path.dart' show GlassEffectivePath;
export 'src/core/glass_render_mode.dart' show GlassRenderMode;
export 'src/core/glass_shape.dart' hide concentricRadius;
export 'src/core/glass_surface.dart';
export 'src/core/glass_system_colors.dart';
export 'src/core/glass_transition.dart';
export 'src/core/glass_variant.dart';
export 'src/core/liquid_glass_theme.dart';
export 'src/core/liquid_glass_theme_data.dart';
export 'src/date_picker/glass_calendar.dart';
export 'src/date_picker/glass_date_picker.dart';
export 'src/date_picker/glass_date_picker_mode.dart';
export 'src/date_picker/glass_date_picker_style.dart';
export 'src/date_picker/glass_date_wheel.dart';
export 'src/date_picker/glass_multi_date_picker.dart';
export 'src/date_picker/multi_date_picker_metrics.dart';
export 'src/date_picker/show_glass_date_picker.dart';
export 'src/dialog/glass_alert_action_order.dart';
export 'src/dialog/glass_dialog_action.dart';
export 'src/dialog/show_glass_alert.dart';
export 'src/dialog/show_glass_confirmation_dialog.dart';
export 'src/disclosure/glass_disclosure_group.dart';
export 'src/empty_state/glass_empty_state.dart';
export 'src/foreground/glass_backdrop_source.dart' show GlassBackdropSource;
export 'src/foreground/glass_foreground.dart';
export 'src/foreground/glass_label_style.dart';
export 'src/full_screen_cover/glass_full_screen_cover_drag_configuration.dart';
export 'src/full_screen_cover/glass_full_screen_cover_handle.dart';
export 'src/full_screen_cover/show_glass_full_screen_cover.dart';
export 'src/gauge/glass_gauge.dart';
export 'src/gauge/glass_gauge_style.dart';
export 'src/glass_effect.dart';
export 'src/group/glass_group.dart' show GlassGroup;
export 'src/inspector/glass_inspector.dart';
export 'src/label/glass_label.dart';
export 'src/label/glass_label_layout.dart';
export 'src/layer/glass_layer_scope.dart' show GlassLayerScope;
export 'src/layer/glass_overlay_content.dart';
export 'src/link/glass_link.dart';
export 'src/link/glass_share_link.dart';
export 'src/liquid_glass.dart' show LiquidGlass;
export 'src/list/glass_form.dart';
export 'src/list/glass_group_box.dart';
export 'src/list/glass_list_section.dart';
export 'src/list/glass_list_tile.dart';
export 'src/list/glass_plain_list.dart' hide PlainListScope;
export 'src/list/glass_sidebar_list.dart';
export 'src/list/sidebar_metrics.dart';
export 'src/menu/glass_menu_button.dart';
export 'src/menu/glass_menu_controller.dart' show GlassMenuController;
export 'src/menu/glass_menu_item.dart';
export 'src/menu/glass_menu_placement.dart';
export 'src/native/glass_batch.dart' show GlassBatch;
export 'src/navigation/glass_back_button.dart' show GlassBackButton;
export 'src/navigation/glass_bar_item.dart';
export 'src/navigation/glass_large_title_scroll_view.dart';
export 'src/navigation/glass_navigation_bar.dart';
export 'src/navigation/glass_scroll_edge.dart';
export 'src/navigation/glass_scroll_edge_style.dart';
export 'src/navigation/sliver_glass_navigation_bar.dart'
    show SliverGlassNavigationBar;
export 'src/page_control/glass_page_control.dart';
export 'src/page_control/glass_page_view.dart';
export 'src/paste/glass_paste_button.dart';
export 'src/paste/paste_button_metrics.dart';
export 'src/photos_picker/glass_photo_import_controller.dart'
    show GlassPhotoImportController;
export 'src/photos_picker/glass_photo_import_progress.dart';
export 'src/photos_picker/glass_photos_picker.dart';
export 'src/photos_picker/glass_photos_picker_filter.dart';
export 'src/photos_picker/glass_picked_photo.dart';
export 'src/photos_picker/glass_picked_photos.dart';
export 'src/photos_picker/pick_glass_photos.dart';
export 'src/picker/glass_picker.dart';
export 'src/picker/glass_picker_item.dart';
export 'src/picker/glass_picker_style.dart';
export 'src/popover/glass_popover_anchor.dart';
export 'src/popover/show_glass_popover.dart';
export 'src/progress/glass_progress_indicator.dart';
export 'src/progress/glass_progress_style.dart';
export 'src/refresh/glass_refresh.dart';
export 'src/refresh/glass_refresh_indicator.dart';
export 'src/refresh/glass_refresh_scroll_physics.dart';
export 'src/refresh/sliver_glass_refresh.dart';
export 'src/safe_area_bar/glass_bottom_action_bar.dart';
export 'src/safe_area_bar/glass_safe_area_bar.dart';
export 'src/scaffold/glass_bottom_accessory.dart';
export 'src/scaffold/glass_page_color.dart';
export 'src/scaffold/glass_scaffold.dart';
export 'src/scroll_indicators/glass_scroll_indicator_visibility.dart';
export 'src/scroll_indicators/glass_scroll_indicators.dart';
export 'src/search/glass_search_controller.dart';
export 'src/search/glass_search_field.dart';
export 'src/search/glass_search_suggestion.dart';
export 'src/search/glass_search_suggestion_row.dart';
export 'src/search/glass_searchable.dart';
export 'src/search/glass_searchable_placement.dart';
export 'src/search/search_cancel_button.dart';
export 'src/sheet/glass_sheet.dart';
export 'src/sheet/glass_sheet_detent.dart';
export 'src/sheet/show_glass_sheet.dart';
export 'src/split_view/glass_split_view.dart';
export 'src/split_view/glass_split_view_column.dart';
export 'src/split_view/glass_split_view_controller.dart';
export 'src/split_view/glass_split_view_sidebar_button.dart';
export 'src/stepper/glass_stepper.dart';
export 'src/swipe/glass_swipe_action.dart';
export 'src/swipe/glass_swipe_actions.dart';
export 'src/symbol/glass_symbol.dart';
export 'src/tab_bar/glass_material_tab_bar_style.dart';
export 'src/tab_bar/glass_tab_bar.dart';
export 'src/tab_bar/glass_tab_bar_item.dart';
export 'src/tab_bar/glass_tab_bar_minimize_behavior.dart';
export 'src/tab_bar/glass_tab_bar_style.dart';
export 'src/text_field/glass_text_editor.dart';
export 'src/text_field/glass_text_field.dart';
export 'src/text_field/text_field_metrics.dart';
export 'src/text_selection/glass_text_selection_toolbar.dart';
export 'src/text_selection/text_selection_toolbar_metrics.dart';
export 'src/tip/glass_popover_tip.dart';
export 'src/tip/glass_tip.dart';
export 'src/tip/glass_tip_controller.dart';
export 'src/tip/glass_tip_view.dart';
export 'src/toast/glass_toast_action.dart';
export 'src/toast/glass_toast_handle.dart';
export 'src/toast/show_glass_toast.dart';
export 'src/toggle_button/glass_toggle_button.dart';
export 'src/toggle_button/toggle_button_metrics.dart';
export 'src/toolbar/glass_keyboard_toolbar.dart';
export 'src/toolbar/glass_toolbar.dart';
export 'src/toolbar/glass_toolbar_spacer.dart';
export 'src/wheel_picker/glass_wheel_picker.dart';
export 'src/zoom_transition/glass_zoom_page_route.dart'
    show GlassZoomPageRoute, pushGlassZoom;
export 'src/zoom_transition/glass_zoom_source.dart';
