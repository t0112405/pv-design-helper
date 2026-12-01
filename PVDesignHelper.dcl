// ============================================================================
// PVDesignHelper.dcl — 光伏组件排布、组串接线与电缆计算书面板 (UTF-8 中文版)
// 配套文件: PVDesignHelper.lsp (AutoCAD for Mac / Windows 通用)
// 支持 3 档可调尺寸: 紧凑(小屏 _s) / 标准 / 宽屏(大屏 _l)
// ============================================================================

// -------------------- 公共窗口尺寸调节栏 --------------------
pv_size_bar : row {
  : popup_list {
    key = "pop_dlg_size";
    label = "窗口尺寸:";
    edit_width = 16;
  }
  : button {
    key = "btn_sz_down";
    label = "缩小(-)";
    width = 9;
    fixed_width = true;
  }
  : button {
    key = "btn_sz_up";
    label = "放大(+)";
    width = 9;
    fixed_width = true;
  }
  : spacer { width = 10; }
}

// ============================================================================
// 1. PVARRAY 组件排布参数面板 (紧凑 / 标准 / 宽屏)
// ============================================================================
pv_arr_left : column {
  : boxed_column {
    label = "组件规格与朝向";
    : popup_list {
      key = "pop_mod_preset";
      label = "常用规格预设:";
      edit_width = 24;
    }
    : row {
      : edit_box {
        key = "ed_mod_l";
        label = "长边 L (mm):";
        edit_width = 8;
        edit_limit = 16;
      }
      : edit_box {
        key = "ed_mod_w";
        label = "短边 W (mm):";
        edit_width = 8;
        edit_limit = 16;
      }
    }
    : row {
      : edit_box {
        key = "ed_mod_wp";
        label = "单块功率(Wp):";
        edit_width = 8;
        edit_limit = 16;
      }
      : edit_box {
        key = "ed_tilt";
        label = "安装倾角(度):";
        edit_width = 8;
        edit_limit = 16;
      }
    }
    : radio_row {
      key = "rg_orient";
      label = "摆放方式:";
      : radio_button {
        key = "rb_ori_v";
        label = "竖排 (短边东西向)";
      }
      : radio_button {
        key = "rb_ori_h";
        label = "横排 (长边东西向)";
      }
    }
  }

  : boxed_column {
    label = "横向通道 (左右方向，不填=不设通道)";
    : row {
      : edit_box {
        key = "ed_ch_x_n";
        label = "每几列设通道:";
        edit_width = 5;
        edit_limit = 8;
      }
      : edit_box {
        key = "ed_ch_x_w";
        label = "通道宽(mm):";
        edit_width = 7;
        edit_limit = 16;
      }
      : edit_box {
        key = "ed_gap_x";
        label = "净距:";
        edit_width = 6;
        edit_limit = 16;
      }
    }
  }

  : boxed_column {
    label = "竖向通道 (上下方向，不填=不设通道)";
    : row {
      : edit_box {
        key = "ed_ch_y_n";
        label = "每几排设通道:";
        edit_width = 5;
        edit_limit = 8;
      }
      : edit_box {
        key = "ed_ch_y_w";
        label = "通道宽(mm):";
        edit_width = 7;
        edit_limit = 16;
      }
      : edit_box {
        key = "ed_gap_y";
        label = "净距:";
        edit_width = 6;
        edit_limit = 16;
      }
    }
  }

  : boxed_column {
    label = "安全退距与排布方式";
    : row {
      : edit_box {
        key = "ed_clr_bnd";
        label = "至边界距离(mm):";
        edit_width = 7;
        edit_limit = 16;
      }
      : edit_box {
        key = "ed_clr_obs";
        label = "至障碍距离(mm):";
        edit_width = 7;
        edit_limit = 16;
      }
    }
    : row {
      : popup_list {
        key = "pop_align";
        label = "对齐方式:";
        edit_width = 18;
      }
    }
    : row {
      : toggle {
        key = "tg_clear_old";
        label = "重排前清除本区已有组件";
        value = "1";
      }
      : text {
        key = "txt_arr_opts";
        label = "[√] 清除已有组件";
        width = 22;
      }
    }
  }
}

pv_arr_btns : row {
  : spacer { width = 20; }
  : button {
    key = "btn_ok";
    label = "确定并排布";
    width = 16;
    fixed_width = true;
  }
  : spacer { width = 3; }
  : button {
    key = "btn_cancel";
    label = "取消";
    width = 12;
    fixed_width = true;
    is_cancel = true;
  }
  : spacer { width = 20; }
}

pv_array_dlg_s : dialog {
  label = "光伏组件自动排布参数设置 (PVARRAY - 紧凑)";
  : pv_size_bar {}
  : row {
    : pv_arr_left {}
    : boxed_column {
      label = "排布例图";
      : image { key = "img_preview"; width = 30; height = 12; fixed_width = true; fixed_height = true; color = 0; }
      : text { key = "txt_prev_1"; label = "投影"; width = 34; }
      : text { key = "txt_prev_2"; label = "通道"; width = 34; }
      : text { key = "txt_prev_3"; label = "退距"; width = 34; }
      : text { key = "txt_prev_legend"; label = "绿框=边界 蓝块=组件 黄带=通道"; width = 34; }
      : button { key = "btn_refresh"; label = "刷新例图"; width = 14; fixed_width = true; alignment = centered; }
    }
  }
  : text { key = "arr_status"; label = "提示: 调整参数后点击确定排布组件。"; width = 80; }
  : pv_arr_btns {}
}

pv_array_dlg : dialog {
  label = "光伏组件自动排布参数设置 (PVARRAY)";
  : pv_size_bar {}
  : row {
    : pv_arr_left {}
    : boxed_column {
      label = "组件排布实时例图 (随参数自动更新)";
      : image { key = "img_preview"; width = 40; height = 17; fixed_width = true; fixed_height = true; color = 0; }
      : text { key = "txt_prev_1"; label = "单块投影: 1134 x 2278 mm (竖排)"; width = 44; }
      : text { key = "txt_prev_2"; label = "横向: 不设通道 | 竖向: 每2排留800mm"; width = 44; }
      : text { key = "txt_prev_3"; label = "退距: 边界 500mm | 障碍 300mm | 居中对称"; width = 44; }
      : text { key = "txt_prev_legend"; label = "绿框=边界  蓝块=组件  黄带=通道"; width = 44; }
      : button { key = "btn_refresh"; label = "刷新例图"; width = 16; fixed_width = true; alignment = centered; }
    }
  }
  : text { key = "arr_status"; label = "提示: 通道留空或填 0 表示不设该方向通道，例图自动联动刷新。"; width = 92; }
  : pv_arr_btns {}
}

pv_array_dlg_l : dialog {
  label = "光伏组件自动排布参数设置 (PVARRAY - 宽屏)";
  : pv_size_bar {}
  : row {
    : pv_arr_left {}
    : boxed_column {
      label = "组件排布实时例图 (大屏预览)";
      : image { key = "img_preview"; width = 50; height = 21; fixed_width = true; fixed_height = true; color = 0; }
      : text { key = "txt_prev_1"; label = "单块投影"; width = 54; }
      : text { key = "txt_prev_2"; label = "通道"; width = 54; }
      : text { key = "txt_prev_3"; label = "退距"; width = 54; }
      : text { key = "txt_prev_legend"; label = "绿框=边界  蓝块=组件  黄带=通道  绿括号=组排"; width = 54; }
      : button { key = "btn_refresh"; label = "刷新例图"; width = 16; fixed_width = true; alignment = centered; }
    }
  }
  : text { key = "arr_status"; label = "提示: 通道留空或填 0 表示不设该方向通道，例图自动联动刷新。"; width = 104; }
  : pv_arr_btns {}
}


// ============================================================================
// 2. PVSTRING 组串与逆变器配置主面板 (瘦身 + 3 档可调尺寸)
// ============================================================================
pv_str_top : boxed_column {
  label = "已选组件与组串切分";
  : text {
    key = "txt_summary";
    label = "已选组件: 0 块 | 总直流容量: 0.00 kWp | 预计组串: 0 串 | 余量: 0 块";
    width = 88;
  }
  : row {
    : edit_box {
      key = "ed_str_wp";
      label = "单块功率(Wp):";
      edit_width = 7;
      edit_limit = 12;
    }
    : edit_box {
      key = "ed_str_n";
      label = "每串块数:";
      edit_width = 5;
      edit_limit = 8;
    }
    : popup_list {
      key = "pop_str_mode";
      label = "走线:";
      edit_width = 15;
    }
    : popup_list {
      key = "pop_str_corner";
      label = "起串角:";
      edit_width = 16;
    }
    : toggle {
      key = "tg_keep_rem";
      label = "余量成串";
      value = "0";
      width = 13;
    }
  }
}

pv_str_inv_cfg : boxed_column {
  label = "逆变器自动选型参数 (可在下方清单直接修改各台容量后点击“按容量配组件”)";
  : row {
    : popup_list {
      key = "pop_main_kw";
      label = "主力机型:";
      edit_width = 13;
    }
    : edit_box {
      key = "ed_dcac";
      label = "目标容配比:";
      edit_width = 6;
      edit_limit = 10;
    }
    : edit_box {
      key = "ed_max_str";
      label = "单台最多串(0不限):";
      edit_width = 5;
      edit_limit = 8;
    }
    : edit_box {
      key = "ed_inv_start";
      label = "起始编号:";
      edit_width = 10;
      edit_limit = 24;
    }
  }
}

pv_str_inv_btns : column {
  : button { key = "btn_auto_inv";  label = "自动选型重算"; width = 14; fixed_width = true; }
  : button { key = "btn_cap_alloc"; label = "按容量配组件"; width = 14; fixed_width = true; }
  : button { key = "btn_add_inv";   label = "+ 增加一台";   width = 14; fixed_width = true; }
  : button { key = "btn_del_inv";   label = "- 删除选中台"; width = 14; fixed_width = true; }
}

pv_str_edit : boxed_column {
  label = "手动修改当前选中逆变器";
  : row {
    : edit_box   { key = "ed_sel_name";   label = "名称:";     edit_width = 9;  edit_limit = 24; }
    : popup_list { key = "pop_sel_kw";    label = "功率预设:"; edit_width = 10; }
    : edit_box   { key = "ed_sel_kw";     label = "功率(kW):"; edit_width = 6;  edit_limit = 12; }
    : edit_box   { key = "ed_sel_str";    label = "串数:";     edit_width = 4;  edit_limit = 8; }
    : button     { key = "btn_apply_inv"; label = "应用";      width = 8;  fixed_width = true; }
    : button     { key = "btn_fit_kw";    label = "自动配功率";width = 12; fixed_width = true; }
  }
}

pv_str_cab_bar : boxed_row {
  label = "直流电缆算量、通道排线与压降校核 (点击右侧按钮展开详细计算书)";
  : text {
    key = "txt_cab_brief";
    label = "自带线 +300/-300mm | 1x4mm2(70℃) | 贴邻45mm | 跳线预估 0处/0.0m";
    width = 62;
  }
  : button {
    key = "btn_cab_calc";
    label = "电缆算量与压降计算书...";
    width = 24;
    fixed_width = true;
  }
}

pv_str_opts : boxed_column {
  label = "编号、逆变器排布与出图选项";
  : row {
    : popup_list { key = "pop_id_mode"; label = "组串编号:";   edit_width = 22; }
    : edit_box   { key = "ed_str_pre";  label = "全局起始号:"; edit_width = 9; edit_limit = 24; }
    : popup_list { key = "pop_inv_dir"; label = "逆变器并排:"; edit_width = 16; }
  }
  : row {
    : popup_list { key = "pop_hr_mode";  label = "汇流线:"; edit_width = 20; }
    : toggle     { key = "tg_place_inv"; label = "布置逆变器图标"; value = "1"; width = 20; }
    : toggle     { key = "tg_show_hr";   label = "显示组串汇流线"; value = "1"; width = 22; }
  }
  : row {
    : toggle { key = "tg_inv_auto";  label = "点第1台后其余自动排齐"; value = "1"; width = 26; }
    : toggle { key = "tg_clear_str"; label = "重排前清除本区旧逆变器及接线"; value = "1"; width = 32; }
    : toggle { key = "tg_area_note"; label = "绘制装机概览框"; value = "1"; width = 22; }
  }
  : text {
    key = "txt_str_opts";
    label = "当前勾选: [√]布置逆变器  [√]正负双线沿通道  [√]自动排齐  [√]清除旧接线  [√]概览框";
    width = 88;
  }
}

pv_str_btns : row {
  : spacer { width = 22; }
  : button { key = "btn_ok";     label = "确定并生成接线"; width = 18; fixed_width = true; }
  : spacer { width = 3; }
  : button { key = "btn_cancel"; label = "取消";           width = 12; fixed_width = true; is_cancel = true; }
  : spacer { width = 22; }
}

pv_string_dlg_s : dialog {
  label = "光伏组串与逆变器配置 (PVSTRING - 紧凑小屏)";
  : pv_size_bar {}
  : pv_str_top {}
  : pv_str_inv_cfg {}
  : boxed_column {
    label = "逆变器配置清单 (改好各台容量后点右侧“按容量配组件”)";
    : row {
      : list_box { key = "inv_list"; width = 64; height = 4; fixed_width_font = true; }
      : pv_str_inv_btns {}
    }
    : row {
      : text   { key = "txt_inv_tot"; label = "合计"; width = 58; }
      : toggle { key = "tg_tune_len"; label = "跨机微调串长(±2块)"; value = "1"; width = 22; }
    }
  }
  : pv_str_edit {}
  : pv_str_cab_bar {}
  : pv_str_opts {}
  : text { key = "str_status"; label = "提示: 逆变器参数已自动匹配，可直接修改各台容量后点击「按容量配组件」。"; width = 82; }
  : pv_str_btns {}
}

pv_string_dlg : dialog {
  label = "光伏自动组串与逆变器配置 (PVSTRING)";
  : pv_size_bar {}
  : pv_str_top {}
  : pv_str_inv_cfg {}
  : boxed_column {
    label = "逆变器配置清单 (选中行改好各台容量后，点右侧“按容量配组件”自动均衡容配比)";
    : row {
      : list_box { key = "inv_list"; width = 76; height = 6; fixed_width_font = true; }
      : pv_str_inv_btns {}
    }
    : row {
      : text   { key = "txt_inv_tot"; label = "合计"; width = 64; }
      : toggle { key = "tg_tune_len"; label = "跨机微调串长(±2块)"; value = "1"; width = 22; }
    }
  }
  : pv_str_edit {}
  : pv_str_cab_bar {}
  : pv_str_opts {}
  : text { key = "str_status"; label = "提示: 修改下方各台容量后，点击「按容量配组件」自动均衡分配组件数。"; width = 88; }
  : pv_str_btns {}
}

pv_string_dlg_l : dialog {
  label = "光伏自动组串与逆变器配置 (PVSTRING - 宽屏大屏)";
  : pv_size_bar {}
  : pv_str_top {}
  : pv_str_inv_cfg {}
  : boxed_column {
    label = "逆变器配置清单 (宽屏视图 - 改好各台容量后点右侧“按容量配组件”)";
    : row {
      : list_box { key = "inv_list"; width = 94; height = 10; fixed_width_font = true; }
      : pv_str_inv_btns {}
    }
    : row {
      : text   { key = "txt_inv_tot"; label = "合计"; width = 82; }
      : toggle { key = "tg_tune_len"; label = "跨机微调串长(±2块)"; value = "1"; width = 22; }
    }
  }
  : pv_str_edit {}
  : pv_str_cab_bar {}
  : pv_str_opts {}
  : text { key = "str_status"; label = "提示: 修改下方各台容量后，点击「按容量配组件」自动均衡分配组件数。"; width = 106; }
  : pv_str_btns {}
}


// ============================================================================
// 3. 直流电缆算量、通道排线与压降校核详细计算书面板 (独立子面板 / PVCALC)
// ============================================================================
pv_calc_top_bar : row {
  : popup_list { key = "pop_dlg_size"; label = "窗口尺寸:"; edit_width = 16; }
  : button     { key = "btn_sz_down";  label = "缩小(-)";   width = 9; fixed_width = true; }
  : button     { key = "btn_sz_up";    label = "放大(+)";   width = 9; fixed_width = true; }
  : text       { key = "txt_calc_mode"; label = "模式: 试算预览"; width = 36; }
}

pv_calc_params : boxed_column {
  label = "算量、通道排线与压降校核参数 (修改后点「重新计算」即时更新过程)";
  : row {
    : edit_box { key = "ed_str_cpos"; label = "自带正极(mm):"; edit_width = 6; edit_limit = 10; }
    : edit_box { key = "ed_str_cneg"; label = "自带负极(mm):"; edit_width = 6; edit_limit = 10; }
    : edit_box { key = "ed_cab_bend"; label = "接头损耗(mm):"; edit_width = 5; edit_limit = 10; }
    : edit_box { key = "ed_min_jump"; label = "最小跳线(m):";  edit_width = 5; edit_limit = 10; }
  }
  : row {
    : edit_box { key = "ed_adj_add";  label = "紧邻换排(m):";    edit_width = 5; edit_limit = 10; }
    : edit_box { key = "ed_crs_add";  label = "跨通道余量(m):";  edit_width = 5; edit_limit = 10; }
    : edit_box { key = "ed_end_drop"; label = "端头返线(m/极):"; edit_width = 5; edit_limit = 10; }
    : edit_box { key = "ed_cab_k";    label = "采购余量系数:";   edit_width = 5; edit_limit = 8; }
  }
  : row {
    : edit_box { key = "ed_cab_area"; label = "电缆截面(mm2):"; edit_width = 5; edit_limit = 8; }
    : edit_box { key = "ed_cab_temp"; label = "导体温度(℃):";   edit_width = 5; edit_limit = 8; }
    : edit_box { key = "ed_mod_vmp";  label = "组件Vmp(V):";    edit_width = 6; edit_limit = 10; }
    : edit_box { key = "ed_mod_imp";  label = "组件Imp(A):";    edit_width = 6; edit_limit = 10; }
  }
  : row {
    : edit_box { key = "ed_pn_gap";   label = "正负贴邻距(mm):"; edit_width = 5; edit_limit = 10; }
    : edit_box { key = "ed_bnd_gap";  label = "线束间距(mm):";   edit_width = 5; edit_limit = 10; }
    : edit_box { key = "ed_ref_dist"; label = "试算单程距(m):";  edit_width = 5; edit_limit = 10; }
    : toggle   { key = "tg_neg_dash"; label = "负极线用虚线";    value = "1"; width = 18; }
  }
}

pv_calc_btns : row {
  : button { key = "btn_recalc";  label = "重新计算";         width = 12; fixed_width = true; }
  : button { key = "btn_exp_doc"; label = "导出计算书(.txt)"; width = 18; fixed_width = true; }
  : button { key = "btn_cad_tbl"; label = "生成CAD计算书表格";width = 20; fixed_width = true; }
  : spacer { width = 2; }
  : button { key = "btn_ok";      label = "确定保存参数";     width = 15; fixed_width = true; }
  : button { key = "btn_cancel";  label = "关闭";             width = 10; fixed_width = true; is_cancel = true; }
}

pv_cable_calc_dlg_s : dialog {
  label = "直流电缆算量与压降详细计算书 (紧凑小屏)";
  : pv_calc_top_bar {}
  : pv_calc_params {}
  : boxed_column {
    label = "详细计算公式、逐步演算过程与校核结论 (可上下滚动查看)";
    : list_box { key = "lst_calc_detail"; width = 80; height = 10; fixed_width_font = true; }
  }
  : text { key = "calc_status"; label = "提示: 可修改参数后点击「重新计算」，并导出文档或生成 CAD 表格。"; width = 82; }
  : pv_calc_btns {}
}

pv_cable_calc_dlg : dialog {
  label = "光伏直流电缆算量、压降校核与桥架选型详细计算书";
  : pv_calc_top_bar {}
  : pv_calc_params {}
  : boxed_column {
    label = "详细计算公式、逐步演算过程与校核结论 (可上下滚动查看)";
    : list_box { key = "lst_calc_detail"; width = 94; height = 15; fixed_width_font = true; }
  }
  : text { key = "calc_status"; label = "提示: 可修改参数后点击「重新计算」，并导出文档或生成 CAD 计算书表格。"; width = 94; }
  : pv_calc_btns {}
}

pv_cable_calc_dlg_l : dialog {
  label = "光伏直流电缆算量、压降校核与桥架选型详细计算书 (宽屏大屏)";
  : pv_calc_top_bar {}
  : pv_calc_params {}
  : boxed_column {
    label = "详细计算公式、逐步演算过程与校核结论 (宽屏完整视图)";
    : list_box { key = "lst_calc_detail"; width = 114; height = 22; fixed_width_font = true; }
  }
  : text { key = "calc_status"; label = "提示: 可修改参数后点击「重新计算」，并导出文档或生成 CAD 计算书表格。"; width = 114; }
  : pv_calc_btns {}
}
