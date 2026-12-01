;;; ============================================================================
;;; PVDesignHelper_Win2020.lsp — Windows 11 + AutoCAD 2020 光伏辅助设计专版
;;; ============================================================================
;;; 专版特性 (Windows 11 + AutoCAD 2020 简体中文版专属优化，单文件自包含):
;;;   1. 四重防乱码: GBK(CP936)+CRLF 源码 + 内嵌全中文 GBK 面板 + 自动建 PV_ZH 中文字体样式 + GBK 中文报表/CSV。
;;;   2. 极速引擎: 全面启用 Visual LISP (vl-sort / vl-remove / vl-string-trim) 与 ActiveX COM
;;;      (StartUndoMark / SortentsTable 毫秒置顶 / GetBoundingBox)，反应速度大幅提升。
;;;   3. 零依赖自包含: 内置完整中文 DCL 面板，只需拷贝本单个 .lsp 文件即可 APPLOAD 使用。
;;;   4. 默认绘图单位: 毫米 (mm)。
;;;
;;; 包含命令:
;;;   PVINIT   - 一键创建标准光伏图层与防乱码中文字体样式 (PV_ZH)
;;;   PVARRAY  - 可视化全中文排布面板 + 实时例图，支持通道与障碍避让
;;;   PVSTRING - 可视化全中文组串与逆变器配置（紧凑双排块、方案B远距零头隔离、跨串通道绕行、
;;;              保形多角起串朝向、按容量配组件、圆周收口汇流线、近邻合并标牌、遮罩文字置顶）
;;;   PVCALC   - 直流电缆算量、压降校核与桥架选型详细计算书（支持中文 .txt 导出并一键打开）
;;;   PVTABLE  - 汇流汇总表（CAD 表 + 中文 GBK CSV 导出，Excel 双击直开零乱码并支持一键打开）
;;;   PVTOP    - 一键置顶全图所有光伏遮罩文字与逆变器圆标（ActiveX 毫秒级刷新层级）
;;;   PVHR     - 一键显隐全图直流汇流线 (PV_DC_POS / PV_DC_NEG / PV_INVERTER_LINE)
;;;   PVSTAT   - 一键统计组件数、组串数与装机容量 (kWp / MWp)
;;;   PVCLEAN  - 一键清理组串接线、标注与汇总表
;;; ============================================================================

(vl-load-com)

;;; -------------------- 会话级默认参数（运行后会自动记忆上次输入） --------------------
(if (null *PV-MOD-L*)       (setq *PV-MOD-L*       2278.0))   ; 组件长边 (mm)
(if (null *PV-MOD-W*)       (setq *PV-MOD-W*       1134.0))   ; 组件短边 (mm)
(if (null *PV-MOD-WP*)      (setq *PV-MOD-WP*      580.0))    ; 单块组件功率 (Wp)
(if (null *PV-ORIENT*)      (setq *PV-ORIENT*      "V"))      ; 排布方向: V=竖排(短边东西), H=横排(长边东西)
(if (null *PV-TILT*)        (setq *PV-TILT*        0.0))      ; 组件安装倾角 (度，用于南北向投影折算)
(if (null *PV-GAP-X*)        (setq *PV-GAP-X*        20.0))     ; 横向同组左右组件净距 (mm)
(if (null *PV-CH-X-N*)       (setq *PV-CH-X-N*       0))        ; 横向每几列设通道 (0=不设横向通道)
(if (null *PV-CH-X-W*)       (setq *PV-CH-X-W*       800.0))    ; 横向通道宽度 (mm)
(if (null *PV-GAP-Y*)        (setq *PV-GAP-Y*        20.0))     ; 竖向同组上下排净距 (mm)
(if (null *PV-CH-Y-N*)       (setq *PV-CH-Y-N*       2))        ; 竖向每几排设通道 (0=不设竖向通道)
(if (null *PV-CH-Y-W*)       (setq *PV-CH-Y-W*       800.0))    ; 竖向通道/防阴影净距 (mm)
(if (null *PV-BOUND-CLR*)    (setq *PV-BOUND-CLR*    500.0))    ; 组件至屋面边界退距 (mm)
(if (null *PV-OBS-CLR*)      (setq *PV-OBS-CLR*      300.0))    ; 组件至不可布置区(障碍物)退距 (mm)
(if (null *PV-ALIGN*)        (setq *PV-ALIGN*        "CC"))     ; 排布对齐方式: TL=左上, BL=左下, CC=居中对称
(if (null *PV-CLEAR-IN-BND*) (setq *PV-CLEAR-IN-BND* T))        ; 重排前自动清除当前边界内已有组件
(if (null *PV-STR-N*)             (setq *PV-STR-N*             18))       ; 每串组件数量
(if (null *PV-STR-MODE*)          (setq *PV-STR-MODE*          "S"))      ; 走线方式: S=蛇形, U=双排U形, Z=单向
(if (null *PV-STR-CORNER*)        (setq *PV-STR-CORNER*        "AUTO"))   ; 起串角: AUTO=自动优选, NW/NE/SW/SE
(if (null *PV-INV-PLACE*)         (setq *PV-INV-PLACE*         T))        ; 是否布置逆变器位置图标
(if (null *PV-SHOW-HOMERUN*)      (setq *PV-SHOW-HOMERUN*      T))        ; 是否显示组串至逆变器的汇流线
(if (null *PV-INV-DIR*)           (setq *PV-INV-DIR*           "H"))      ; 逆变器自动并排方向: H=横向, V=竖向
(if (null *PV-INV-AUTO-ALIGN*)    (setq *PV-INV-AUTO-ALIGN*    T))        ; 点选第1台后其余逆变器自动排齐
(if (null *PV-CLEAR-STR-IN-AREA*) (setq *PV-CLEAR-STR-IN-AREA* T))        ; 组串重排前自动清除本区域已有逆变器及接线
(if (null *PV-DRAW-AREA-NOTE*)    (setq *PV-DRAW-AREA-NOTE*    T))        ; 组串完成后绘制本区装机概览框
(if (null *PV-TBL-STYLE*)         (setq *PV-TBL-STYLE*         "D"))      ; 汇总表样式: D=逐串明细表, I=按逆变器精简汇总表

;; 常用光伏组件规格快捷预设: (显示名称 长边L 短边W 功率Wp)
(setq *PV-MOD-PRESETS*
  '(("580Wp (2278 x 1134)" 2278.0 1134.0 580.0)
    ("600Wp (2278 x 1134)" 2278.0 1134.0 600.0)
    ("620Wp (2382 x 1134)" 2382.0 1134.0 620.0)
    ("660Wp (2384 x 1303)" 2384.0 1303.0 660.0)
    ("700Wp (2384 x 1303)" 2384.0 1303.0 700.0)
    ("550Wp (2279 x 1134)" 2279.0 1134.0 550.0)
    ("自定义规格"          nil    nil    nil))
)
(if (null *PV-STR-PRE*)     (setq *PV-STR-PRE*     "PV1-01")) ; 起始组串编号
(if (null *PV-INV-NAME*)    (setq *PV-INV-NAME*    "1#INV"))  ; 起始逆变器/分区编号
(if (null *PV-INV-MAX-STR*) (setq *PV-INV-MAX-STR* 12))       ; 单台逆变器最大接入组串数 (0=按机型上限)
(if (null *PV-INV-ALLOC*)   (setq *PV-INV-ALLOC*   "F"))      ; 多台分配: F=主力满配尾台降档, E=均分
(if (null *PV-DC-AC-RATIO*) (setq *PV-DC-AC-RATIO* 1.15))     ; 目标容配比 (DC/AC)
(if (null *PV-INV-PREF-KW*) (setq *PV-INV-PREF-KW* 0.0))      ; 首选主力逆变器功率 (kW, 0=自动选档)
(if (null *PV-INV-TUNE-LEN*)(setq *PV-INV-TUNE-LEN* T))       ; 按容量配组件时默认允许跨逆变器微调串长(±2块)
(if (null *PV-CABLE-POS*)   (setq *PV-CABLE-POS*   300.0))    ; 组件自带正极线长 (mm，默认 +300 mm)
(if (null *PV-CABLE-NEG*)   (setq *PV-CABLE-NEG*   300.0))    ; 组件自带负极线长 (mm，默认 -300 mm)
(if (null *PV-CABLE-BEND*)  (setq *PV-CABLE-BEND*  100.0))    ; 单处自带线接头与弯折损耗 (mm)
(if (null *PV-ADJ-ROW-ADD*) (setq *PV-ADJ-ROW-ADD* 0.40))     ; 同支架紧邻换排上下返线余量 (m/处)
(if (null *PV-CROSS-ADD*)   (setq *PV-CROSS-ADD*   0.80))     ; 跨通道/跨支架/跨檩条空间返线余量 (m/处)
(if (null *PV-MIN-JUMPER*)  (setq *PV-MIN-JUMPER*  0.50))     ; 现场制作单根补线/跳线最小下料长度 (m)
(if (null *PV-END-DROP*)      (setq *PV-END-DROP*      2.00))     ; 首尾端头上下桥架/下墙进逆变器返线余量 (m/极)
(if (null *PV-CABLE-K*)       (setq *PV-CABLE-K*       1.05))     ; 直流线缆采购综合余量系数 (1.05 = 含5%余量)
(if (null *PV-HR-MODE*)       (setq *PV-HR-MODE*       "D"))      ; 汇流线模式: D=正负双线沿通道, S=单线示意
(if (null *PV-HR-PN-GAP*)     (setq *PV-HR-PN-GAP*     45.0))     ; 正负极贴邻间距 (mm，默认 45mm 紧贴并排，可调)
(if (null *PV-HR-BUNDLE-GAP*) (setq *PV-HR-BUNDLE-GAP* 150.0))    ; 通道内线束间间距 (mm，相邻组串对中心距)
(if (null *PV-MOD-VMP*)       (setq *PV-MOD-VMP*       41.5))     ; 单块组件工作电压 Vmp (V，直流压降校核用)
(if (null *PV-MOD-IMP*)       (setq *PV-MOD-IMP*       13.98))    ; 单块组件工作电流 Imp (A，直流压降校核用)
(if (null *PV-CABLE-AREA*)    (setq *PV-CABLE-AREA*    4.0))      ; 直流光伏电缆截面 (mm2，默认 4mm2)
(if (null *PV-CABLE-TEMP*)    (setq *PV-CABLE-TEMP*    70.0))     ; 导体工作温度 T (℃，用于修正铜导体电阻率)
(if (null *PV-NEG-DASHED*)    (setq *PV-NEG-DASHED*    T))        ; 负极汇流线采用虚线型(DASHED，便于黑白打印区分)
(if (null *PV-DLG-SIZE*)      (setq *PV-DLG-SIZE*      "M"))      ; 面板尺寸档位: S=紧凑(小屏), M=标准, L=宽屏(大屏)
(if (null *PV-CALC-REF-DIST*) (setq *PV-CALC-REF-DIST* 35.0))     ; 计算书试算参考单程距离 (m，布逆变器前预览用)
(if (null *PV-TBL-H*)       (setq *PV-TBL-H*       350.0))    ; CAD 汇总表文字高度 (mm)

;; 常用光伏组串式逆变器功率档位表: (额定交流功率kW . 典型最大接入组串数)
(setq *PV-INV-CATALOG*
  '((10.0  . 2)  (15.0  . 3)  (20.0  . 4)  (25.0  . 4)
    (30.0  . 6)  (40.0  . 8)  (50.0  . 10) (60.0  . 12)
    (75.0  . 12) (80.0  . 14) (100.0 . 18) (110.0 . 20)
    (125.0 . 22) (150.0 . 24) (175.0 . 24) (225.0 . 28)
    (300.0 . 30) (320.0 . 32))
)
;;; ------------------------------------------------------------------------------------


;;; ============================================================================
;;; 底层工具：图层、排序、字符串与编号递增
;;; ============================================================================

;; ==================== Windows 11 + AutoCAD 2020 ActiveX 极速底座 ====================
(defun pv:win-doc ()
  (vla-get-ActiveDocument (vlax-get-acad-object))
)

;; ActiveX 无命令事务开始/结束（替代慢速 command _.UNDO，支持异常自动回滚）
(defun pv:begin-undo (/ doc)
  (setq doc (vl-catch-all-apply 'pv:win-doc nil))
  (if (and doc (not (vl-catch-all-error-p doc)))
    (vl-catch-all-apply 'vla-StartUndoMark (list doc))
  )
)

(defun pv:end-undo (/ doc)
  (setq doc (vl-catch-all-apply 'pv:win-doc nil))
  (if (and doc (not (vl-catch-all-error-p doc)))
    (vl-catch-all-apply 'vla-EndUndoMark (list doc))
  )
)

;; 创建并维护防乱码中文字体样式 PV_ZH（优先微软雅黑/宋体 TrueType，兜底 txt.shx+gbcbig.shx）
(defun pv:ensure-zh-style (/ doc styles st-obj ok)
  (if (not (tblsearch "STYLE" "PV_ZH"))
    (progn
      (setq ok nil)
      (setq ok
        (not
          (vl-catch-all-error-p
            (vl-catch-all-apply
              '(lambda ()
                 (setq doc    (pv:win-doc)
                       styles (vla-get-TextStyles doc)
                       st-obj (vla-Add styles "PV_ZH"))
                 (if (vl-catch-all-error-p
                       (vl-catch-all-apply 'vla-SetFont
                         (list st-obj "Microsoft YaHei" :vlax-false :vlax-false 134 34)))
                   (vla-SetFont st-obj "SimSun" :vlax-false :vlax-false 134 34)
                 )
               )
              nil
            )
          )
        )
      )
      (if (and (not ok) (not (tblsearch "STYLE" "PV_ZH")))
        (entmake
          '((0 . "STYLE")
            (100 . "AcDbSymbolTableRecord")
            (100 . "AcDbTextStyleTableRecord")
            (2 . "PV_ZH")
            (70 . 0)
            (40 . 0.0)
            (41 . 1.0)
            (50 . 0.0)
            (71 . 0)
            (42 . 2.5)
            (3 . "txt.shx")
            (4 . "gbcbig.shx"))
        )
      )
    )
  )
  (if (tblsearch "STYLE" "PV_ZH") "PV_ZH" "STANDARD")
)

;; ActiveX SortentsTable 毫秒级批量置顶（兼容模型空间与图纸空间，零命令行闪烁）
(defun pv:move-ents-to-top (ent-list / doc blk extd sorttbl vla-objs e ok ss)
  (if ent-list
    (progn
      (setq ok
        (not
          (vl-catch-all-error-p
            (vl-catch-all-apply
              '(lambda ()
                 (setq doc     (pv:win-doc)
                       blk     (if (= (getvar "CVPORT") 1)
                                 (vla-get-PaperSpace doc)
                                 (vla-get-ModelSpace doc))
                       extd    (vla-GetExtensionDictionary blk)
                       sorttbl (vl-catch-all-apply 'vla-GetObject (list extd "ACAD_SORTENTS")))
                 (if (vl-catch-all-error-p sorttbl)
                   (setq sorttbl (vla-AddObject extd "ACAD_SORTENTS" "AcDbSortentsTable"))
                 )
                 (setq vla-objs nil)
                 (foreach e ent-list
                   (if (and e (entget e))
                     (setq vla-objs (cons (vlax-ename->vla-object e) vla-objs))
                   )
                 )
                 (if vla-objs
                   (vlax-invoke sorttbl 'MoveToTop (reverse vla-objs))
                 )
               )
              nil
            )
          )
        )
      )
      (if (not ok)
        (progn
          (setq ss (ssadd))
          (foreach e ent-list (if (and e (entget e)) (ssadd e ss)))
          (if (> (sslength ss) 0) (command "_.DRAWORDER" ss "" "_Front"))
        )
      )
    )
  )
)

;; Windows 11 一键用系统默认程序打开导出文件（Excel 打开 CSV / 记事本打开计算书 TXT）
(defun pv:open-win-file (filepath / win-p)
  (if (and filepath (findfile filepath))
    (progn
      (setq win-p (vl-string-translate "/" "\\" filepath))
      (vl-catch-all-apply 'startapp (list "explorer.exe" (strcat "\"" win-p "\"")))
    )
  )
)

(defun pv:ensure-layer (name color)
  (if (not (tblsearch "LAYER" name))
    (entmake
      (list '(0 . "LAYER")
            '(100 . "AcDbSymbolTableRecord")
            '(100 . "AcDbLayerTableRecord")
            (cons 2 name)
            '(70 . 0)
            (cons 62 color)
            '(6 . "Continuous"))
    )
  )
)

;; 纯 entmake 创建内置 DASHED 虚线型（不依赖外部 acadiso.lin，兼容 Mac/Win 全部图纸）
(defun pv:ensure-dashed-ltype ()
  (if (not (tblsearch "LTYPE" "DASHED"))
    (entmake
      '((0 . "LTYPE")
        (100 . "AcDbSymbolTableRecord")
        (100 . "AcDbLinetypeTableRecord")
        (2 . "DASHED")
        (70 . 0)
        (3 . "Dashed __ __ __")
        (72 . 65)
        (73 . 2)
        (40 . 19.05)
        (49 . 12.7)
        (74 . 0)
        (49 . -6.35)
        (74 . 0))
    )
  )
)

;; 创建或刷新图层颜色与线型（对已存在旧图层同步刷新颜色/线型，并保留当前显隐开关状态）
(defun pv:set-layer-style (name color ltype-name / lent ed cpair old-c new-c lpair)
  (if (and ltype-name (= ltype-name "DASHED"))
    (pv:ensure-dashed-ltype)
  )
  (if (not (tblsearch "LAYER" name))
    (entmake
      (list '(0 . "LAYER")
            '(100 . "AcDbSymbolTableRecord")
            '(100 . "AcDbLayerTableRecord")
            (cons 2 name)
            '(70 . 0)
            (cons 62 color)
            (cons 6 (if (and ltype-name (tblsearch "LTYPE" ltype-name)) ltype-name "Continuous")))
    )
    (progn
      (setq lent (tblobjname "LAYER" name))
      (if lent
        (progn
          (setq ed    (entget lent)
                cpair (assoc 62 ed)
                old-c (if cpair (cdr cpair) color)
                new-c (if (< old-c 0) (- (abs color)) (abs color))
                lpair (assoc 6 ed))
          (if cpair (setq ed (subst (cons 62 new-c) cpair ed)))
          (if (and ltype-name (tblsearch "LTYPE" ltype-name) lpair)
            (setq ed (subst (cons 6 ltype-name) lpair ed))
          )
          (entmod ed)
        )
      )
    )
  )
)

(defun pv:init-layers ()
  (pv:ensure-layer "PV_BOUNDARY" 3)   ; 绿：可布置区域边界
  (pv:ensure-layer "PV_OBSTACLE" 1)   ; 红：障碍物/阴影/通道避让区
  (pv:ensure-layer "PV_MODULE"   4)   ; 青：光伏组件块
  (pv:ensure-layer "PV_STRING_A" 6)   ; 洋红：组串线 A
  (pv:ensure-layer "PV_STRING_B" 2)   ; 黄：组串线 B
  (pv:ensure-layer "PV_STRING_C" 5)   ; 蓝：组串线 C
  (pv:ensure-layer "PV_STRING_D" 30)  ; 橙：组串线 D
  (pv:ensure-layer "PV_LABEL"         7)   ; 白：组串编号与正负极标注
  (pv:ensure-layer "PV_INVERTER"      40)  ; 橙红：逆变器位置及功率标注
  ;; 汇流线采用与组串 4 色完全独立的色号，并对旧图纸已有图层自动刷色
  (pv:set-layer-style "PV_DC_POS"        10  "Continuous")                                ; 亮朱红：正极(+)汇流线
  (pv:set-layer-style "PV_DC_NEG"        130 (if *PV-NEG-DASHED* "DASHED" "Continuous"))  ; 孔雀青蓝(默认虚线)：负极(-)汇流线
  (pv:set-layer-style "PV_INVERTER_LINE" 190 "Continuous")                                ; 亮紫：单线示意汇流线
  (pv:ensure-layer "PV_TABLE"         7)   ; 白：组串汇流汇总表与计算书表格
  (pv:ensure-zh-style)
)

(defun pv:string-layer (idx)
  (nth (rem idx 4) '("PV_STRING_A" "PV_STRING_B" "PV_STRING_C" "PV_STRING_D"))
)

(defun pv:is-digit (ch)
  (not (null (member ch '("0" "1" "2" "3" "4" "5" "6" "7" "8" "9"))))
)

(defun pv:pad-int (n width / neg s)
  (if (< n 0)
    (setq neg "-" s (itoa (- n)))
    (setq neg ""  s (itoa n))
  )
  (while (< (strlen s) width)
    (setq s (strcat "0" s))
  )
  (strcat neg s)
)

(defun pv:parse-id (s / len i end-idx start-idx num-len prefix num-str suffix)
  (setq len (strlen s) i len end-idx nil start-idx nil)
  (while (and (> i 0) (null end-idx))
    (if (pv:is-digit (substr s i 1))
      (setq end-idx i)
      (setq i (1- i))
    )
  )
  (if (null end-idx)
    (list (strcat s "-") 1 2 "")
    (progn
      (setq start-idx end-idx i (1- end-idx))
      (while (and (> i 0) (pv:is-digit (substr s i 1)))
        (setq start-idx i i (1- i))
      )
      (setq num-len (1+ (- end-idx start-idx)))
      (if (> num-len 8)
        (setq start-idx (- (1+ end-idx) 8) num-len 8)
      )
      (setq prefix  (if (> start-idx 1) (substr s 1 (1- start-idx)) "")
            num-str (substr s start-idx num-len)
            suffix  (if (< end-idx len) (substr s (1+ end-idx)) ""))
      (list prefix (atoi num-str) (strlen num-str) suffix)
    )
  )
)

(defun pv:format-id (parsed idx)
  (strcat (nth 0 parsed) (pv:pad-int (+ (nth 1 parsed) idx) (nth 2 parsed)) (nth 3 parsed))
)

;; 自然排序比较（避免 "10#INV" 排在 "2#INV" 之前）
(defun pv:natural-lt (s1 s2 / p1 p2)
  (setq p1 (pv:parse-id s1)
        p2 (pv:parse-id s2))
  (if (and (= (nth 0 p1) (nth 0 p2))
           (= (nth 3 p1) (nth 3 p2)))
    (< (nth 1 p1) (nth 1 p2))
    (< s1 s2)
  )
)

;; 将总组串列表按单台逆变器最大接入串数拆分为多台逆变器分组
;; alloc-mode = "F": 接满一台再增加下一台; "E": 多台尽量均分
(defun pv:split-strings-to-inverters (all-strs max-per-inv alloc-mode / total inv-cnt base extra k take cur grp rem-list groups)
  (setq total (length all-strs))
  (cond
    ((= total 0) nil)
    ((or (<= max-per-inv 0) (<= total max-per-inv))
     (list all-strs)
    )
    (T
     (setq inv-cnt  (/ (+ total max-per-inv -1) max-per-inv)
           base     (/ total inv-cnt)
           extra    (rem total inv-cnt)
           rem-list all-strs
           groups   nil
           k        0)
     (while (and rem-list (< k inv-cnt))
       (setq take (if (= alloc-mode "E")
                    (+ base (if (< k extra) 1 0))
                    (min max-per-inv (length rem-list)))
             grp  nil)
       (while (and (> take 0) rem-list)
         (setq grp      (cons (car rem-list) grp)
               rem-list (cdr rem-list)
               take     (1- take))
       )
       (setq groups (cons (reverse grp) groups)
             k      (1+ k))
     )
     (reverse groups)
    )
  )
)

;; C 级原生排序（基于 Visual LISP vl-sort，带唯一索引包装杜绝重复元素丢失，比纯 LISP 归并快 10~25 倍）
(defun pv:merge-sort (lst cmp / i paired x)
  (if (<= (length lst) 1)
    lst
    (progn
      (setq i 0 paired nil)
      (foreach x lst
        (setq paired (cons (cons i x) paired)
              i      (1+ i))
      )
      (mapcar 'cdr
        (vl-sort (reverse paired)
          '(lambda (a b)
             (apply cmp (list (cdr a) (cdr b)))
           )
        )
      )
    )
  )
)

;; 去除字符串首尾空白
(defun pv:trim (s / len)
  (if (not s)
    ""
    (progn
      (while (and (> (strlen s) 0)
                  (member (substr s 1 1) '(" " "\t" "\r" "\n")))
        (setq s (substr s 2))
      )
      (while (and (> (setq len (strlen s)) 0)
                  (member (substr s len 1) '(" " "\t" "\r" "\n")))
        (setq s (substr s 1 (1- len)))
      )
      s
    )
  )
)

;; 安全解析整数（非合法整数返回 nil）
(defun pv:parse-int (s / len i ok)
  (setq s (pv:trim s) len (strlen s))
  (if (= len 0)
    nil
    (progn
      (setq i 1 ok T)
      (if (member (substr s 1 1) '("+" "-"))
        (if (= len 1) (setq ok nil) (setq i 2))
      )
      (while (and ok (<= i len))
        (if (not (pv:is-digit (substr s i 1)))
          (setq ok nil)
        )
        (setq i (1+ i))
      )
      (if ok (atoi s) nil)
    )
  )
)

;; 安全解析浮点数（非合法数值返回 nil）
(defun pv:parse-real (s / trimmed val)
  (setq trimmed (pv:trim s))
  (if (= trimmed "")
    nil
    (progn
      (setq val (distof trimmed 2))
      val
    )
  )
)

;; 替换列表第 idx 项（0 起始）
(defun pv:replace-nth (lst idx val / res i)
  (setq res nil i 0)
  (foreach it lst
    (setq res (cons (if (= i idx) val it) res)
          i   (1+ i))
  )
  (reverse res)
)

;; 删除列表第 idx 项（0 起始）
(defun pv:remove-nth (lst idx / res i)
  (setq res nil i 0)
  (foreach it lst
    (if (/= i idx)
      (setq res (cons it res))
    )
    (setq i (1+ i))
  )
  (reverse res)
)

;; 字符串右补空格 / 左补空格（用于 DCL list_box 对齐）
(defun pv:pad-right (s w / out)
  (setq out (if s s ""))
  (while (< (strlen out) w)
    (setq out (strcat out " "))
  )
  out
)

(defun pv:pad-left (s w / out)
  (setq out (if s s ""))
  (while (< (strlen out) w)
    (setq out (strcat " " out))
  )
  out
)

;; 格式化功率数值（整数不带多余小数点，小数保留1位）
(defun pv:fmt-kw (kw / r)
  (setq r (float kw))
  (if (< (abs (- r (fix (+ r 0.5)))) 1e-4)
    (itoa (fix (+ r 0.5)))
    (rtos r 2 1)
  )
)


;;; ============================================================================
;;; DCL 面板加载函数 (Windows 11 + AutoCAD 2020 单文件自包含全中文 GBK 面板)
;;; 直接写入系统临时目录为 GBK 编码 .dcl，无需外置 .dcl 文件，零路径依赖、零乱码
;;; ============================================================================

(defun pv:get-temp-dcl-path (/ dir last-ch)
  (setq dir (getvar "TEMPPREFIX"))
  (if (or (null dir) (= dir ""))
    (setq dir (getenv "TEMP"))
  )
  (if (or (null dir) (= dir ""))
    (setq dir "C:\\Temp\\")
  )
  (setq dir (vl-string-translate "/" "\\" dir)
        last-ch (substr dir (strlen dir) 1))
  (if (/= last-ch "\\")
    (setq dir (strcat dir "\\"))
  )
  (strcat dir "PVDesignHelper_Win2020_zh.dcl")
)

(defun pv:write-win-zh-dcl (filepath / fp line)
  (setq fp (open filepath "w"))
  (if (not fp)
    nil
    (progn
      (foreach line
        '(
          "pv_size_bar : row {"
          ": popup_list {"
          "key = \"pop_dlg_size\";"
          "label = \"窗口尺寸:\";"
          "edit_width = 16;"
          "}"
          ": button {"
          "key = \"btn_sz_down\";"
          "label = \"缩小(-)\";"
          "width = 9;"
          "fixed_width = true;"
          "}"
          ": button {"
          "key = \"btn_sz_up\";"
          "label = \"放大(+)\";"
          "width = 9;"
          "fixed_width = true;"
          "}"
          ": spacer { width = 10; }"
          "}"
          "pv_arr_left : column {"
          ": boxed_column {"
          "label = \"组件规格与朝向\";"
          ": popup_list {"
          "key = \"pop_mod_preset\";"
          "label = \"常用规格预设:\";"
          "edit_width = 24;"
          "}"
          ": row {"
          ": edit_box {"
          "key = \"ed_mod_l\";"
          "label = \"长边 L (mm):\";"
          "edit_width = 8;"
          "edit_limit = 16;"
          "}"
          ": edit_box {"
          "key = \"ed_mod_w\";"
          "label = \"短边 W (mm):\";"
          "edit_width = 8;"
          "edit_limit = 16;"
          "}"
          "}"
          ": row {"
          ": edit_box {"
          "key = \"ed_mod_wp\";"
          "label = \"单块功率(Wp):\";"
          "edit_width = 8;"
          "edit_limit = 16;"
          "}"
          ": edit_box {"
          "key = \"ed_tilt\";"
          "label = \"安装倾角(度):\";"
          "edit_width = 8;"
          "edit_limit = 16;"
          "}"
          "}"
          ": radio_row {"
          "key = \"rg_orient\";"
          "label = \"摆放方式:\";"
          ": radio_button {"
          "key = \"rb_ori_v\";"
          "label = \"竖排 (短边东西向)\";"
          "}"
          ": radio_button {"
          "key = \"rb_ori_h\";"
          "label = \"横排 (长边东西向)\";"
          "}"
          "}"
          "}"
          ": boxed_column {"
          "label = \"横向通道 (左右方向，不填=不设通道)\";"
          ": row {"
          ": edit_box {"
          "key = \"ed_ch_x_n\";"
          "label = \"每几列设通道:\";"
          "edit_width = 5;"
          "edit_limit = 8;"
          "}"
          ": edit_box {"
          "key = \"ed_ch_x_w\";"
          "label = \"通道宽(mm):\";"
          "edit_width = 7;"
          "edit_limit = 16;"
          "}"
          ": edit_box {"
          "key = \"ed_gap_x\";"
          "label = \"净距:\";"
          "edit_width = 6;"
          "edit_limit = 16;"
          "}"
          "}"
          "}"
          ": boxed_column {"
          "label = \"竖向通道 (上下方向，不填=不设通道)\";"
          ": row {"
          ": edit_box {"
          "key = \"ed_ch_y_n\";"
          "label = \"每几排设通道:\";"
          "edit_width = 5;"
          "edit_limit = 8;"
          "}"
          ": edit_box {"
          "key = \"ed_ch_y_w\";"
          "label = \"通道宽(mm):\";"
          "edit_width = 7;"
          "edit_limit = 16;"
          "}"
          ": edit_box {"
          "key = \"ed_gap_y\";"
          "label = \"净距:\";"
          "edit_width = 6;"
          "edit_limit = 16;"
          "}"
          "}"
          "}"
          ": boxed_column {"
          "label = \"安全退距与排布方式\";"
          ": row {"
          ": edit_box {"
          "key = \"ed_clr_bnd\";"
          "label = \"至边界距离(mm):\";"
          "edit_width = 7;"
          "edit_limit = 16;"
          "}"
          ": edit_box {"
          "key = \"ed_clr_obs\";"
          "label = \"至障碍距离(mm):\";"
          "edit_width = 7;"
          "edit_limit = 16;"
          "}"
          "}"
          ": row {"
          ": popup_list {"
          "key = \"pop_align\";"
          "label = \"对齐方式:\";"
          "edit_width = 18;"
          "}"
          "}"
          ": row {"
          ": toggle {"
          "key = \"tg_clear_old\";"
          "label = \"重排前清除本区已有组件\";"
          "value = \"1\";"
          "}"
          ": text {"
          "key = \"txt_arr_opts\";"
          "label = \"[√] 清除已有组件\";"
          "width = 22;"
          "}"
          "}"
          "}"
          "}"
          "pv_arr_btns : row {"
          ": spacer { width = 20; }"
          ": button {"
          "key = \"btn_ok\";"
          "label = \"确定并排布\";"
          "width = 16;"
          "fixed_width = true;"
          "}"
          ": spacer { width = 3; }"
          ": button {"
          "key = \"btn_cancel\";"
          "label = \"取消\";"
          "width = 12;"
          "fixed_width = true;"
          "is_cancel = true;"
          "}"
          ": spacer { width = 20; }"
          "}"
          "pv_array_dlg_s : dialog {"
          "label = \"光伏组件自动排布参数设置 (PVARRAY - 紧凑)\";"
          ": pv_size_bar {}"
          ": row {"
          ": pv_arr_left {}"
          ": boxed_column {"
          "label = \"排布例图\";"
          ": image { key = \"img_preview\"; width = 30; height = 12; fixed_width = true; fixed_height = true; color = 0; }"
          ": text { key = \"txt_prev_1\"; label = \"投影\"; width = 34; }"
          ": text { key = \"txt_prev_2\"; label = \"通道\"; width = 34; }"
          ": text { key = \"txt_prev_3\"; label = \"退距\"; width = 34; }"
          ": text { key = \"txt_prev_legend\"; label = \"绿框=边界 蓝块=组件 黄带=通道\"; width = 34; }"
          ": button { key = \"btn_refresh\"; label = \"刷新例图\"; width = 14; fixed_width = true; alignment = centered; }"
          "}"
          "}"
          ": text { key = \"arr_status\"; label = \"提示: 调整参数后点击确定排布组件。\"; width = 80; }"
          ": pv_arr_btns {}"
          "}"
          "pv_array_dlg : dialog {"
          "label = \"光伏组件自动排布参数设置 (PVARRAY)\";"
          ": pv_size_bar {}"
          ": row {"
          ": pv_arr_left {}"
          ": boxed_column {"
          "label = \"组件排布实时例图 (随参数自动更新)\";"
          ": image { key = \"img_preview\"; width = 40; height = 17; fixed_width = true; fixed_height = true; color = 0; }"
          ": text { key = \"txt_prev_1\"; label = \"单块投影: 1134 x 2278 mm (竖排)\"; width = 44; }"
          ": text { key = \"txt_prev_2\"; label = \"横向: 不设通道 | 竖向: 每2排留800mm\"; width = 44; }"
          ": text { key = \"txt_prev_3\"; label = \"退距: 边界 500mm | 障碍 300mm | 居中对称\"; width = 44; }"
          ": text { key = \"txt_prev_legend\"; label = \"绿框=边界  蓝块=组件  黄带=通道\"; width = 44; }"
          ": button { key = \"btn_refresh\"; label = \"刷新例图\"; width = 16; fixed_width = true; alignment = centered; }"
          "}"
          "}"
          ": text { key = \"arr_status\"; label = \"提示: 通道留空或填 0 表示不设该方向通道，例图自动联动刷新。\"; width = 92; }"
          ": pv_arr_btns {}"
          "}"
          "pv_array_dlg_l : dialog {"
          "label = \"光伏组件自动排布参数设置 (PVARRAY - 宽屏)\";"
          ": pv_size_bar {}"
          ": row {"
          ": pv_arr_left {}"
          ": boxed_column {"
          "label = \"组件排布实时例图 (大屏预览)\";"
          ": image { key = \"img_preview\"; width = 50; height = 21; fixed_width = true; fixed_height = true; color = 0; }"
          ": text { key = \"txt_prev_1\"; label = \"单块投影\"; width = 54; }"
          ": text { key = \"txt_prev_2\"; label = \"通道\"; width = 54; }"
          ": text { key = \"txt_prev_3\"; label = \"退距\"; width = 54; }"
          ": text { key = \"txt_prev_legend\"; label = \"绿框=边界  蓝块=组件  黄带=通道  绿括号=组排\"; width = 54; }"
          ": button { key = \"btn_refresh\"; label = \"刷新例图\"; width = 16; fixed_width = true; alignment = centered; }"
          "}"
          "}"
          ": text { key = \"arr_status\"; label = \"提示: 通道留空或填 0 表示不设该方向通道，例图自动联动刷新。\"; width = 104; }"
          ": pv_arr_btns {}"
          "}"
          "pv_str_top : boxed_column {"
          "label = \"已选组件与组串切分\";"
          ": text {"
          "key = \"txt_summary\";"
          "label = \"已选组件: 0 块 | 总直流容量: 0.00 kWp | 预计组串: 0 串 | 余量: 0 块\";"
          "width = 88;"
          "}"
          ": row {"
          ": edit_box {"
          "key = \"ed_str_wp\";"
          "label = \"单块功率(Wp):\";"
          "edit_width = 7;"
          "edit_limit = 12;"
          "}"
          ": edit_box {"
          "key = \"ed_str_n\";"
          "label = \"每串块数:\";"
          "edit_width = 5;"
          "edit_limit = 8;"
          "}"
          ": popup_list {"
          "key = \"pop_str_mode\";"
          "label = \"走线:\";"
          "edit_width = 15;"
          "}"
          ": popup_list {"
          "key = \"pop_str_corner\";"
          "label = \"起串角:\";"
          "edit_width = 16;"
          "}"
          ": toggle {"
          "key = \"tg_keep_rem\";"
          "label = \"余量成串\";"
          "value = \"0\";"
          "width = 13;"
          "}"
          "}"
          "}"
          "pv_str_inv_cfg : boxed_column {"
          "label = \"逆变器自动选型参数 (可在下方清单直接修改各台容量后点击“按容量配组件”)\";"
          ": row {"
          ": popup_list {"
          "key = \"pop_main_kw\";"
          "label = \"主力机型:\";"
          "edit_width = 13;"
          "}"
          ": edit_box {"
          "key = \"ed_dcac\";"
          "label = \"目标容配比:\";"
          "edit_width = 6;"
          "edit_limit = 10;"
          "}"
          ": edit_box {"
          "key = \"ed_max_str\";"
          "label = \"单台最多串(0不限):\";"
          "edit_width = 5;"
          "edit_limit = 8;"
          "}"
          ": edit_box {"
          "key = \"ed_inv_start\";"
          "label = \"起始编号:\";"
          "edit_width = 10;"
          "edit_limit = 24;"
          "}"
          "}"
          "}"
          "pv_str_inv_btns : column {"
          ": button { key = \"btn_auto_inv\";  label = \"自动选型重算\"; width = 14; fixed_width = true; }"
          ": button { key = \"btn_cap_alloc\"; label = \"按容量配组件\"; width = 14; fixed_width = true; }"
          ": button { key = \"btn_add_inv\";   label = \"+ 增加一台\";   width = 14; fixed_width = true; }"
          ": button { key = \"btn_del_inv\";   label = \"- 删除选中台\"; width = 14; fixed_width = true; }"
          "}"
          "pv_str_edit : boxed_column {"
          "label = \"手动修改当前选中逆变器\";"
          ": row {"
          ": edit_box   { key = \"ed_sel_name\";   label = \"名称:\";     edit_width = 9;  edit_limit = 24; }"
          ": popup_list { key = \"pop_sel_kw\";    label = \"功率预设:\"; edit_width = 10; }"
          ": edit_box   { key = \"ed_sel_kw\";     label = \"功率(kW):\"; edit_width = 6;  edit_limit = 12; }"
          ": edit_box   { key = \"ed_sel_str\";    label = \"串数:\";     edit_width = 4;  edit_limit = 8; }"
          ": button     { key = \"btn_apply_inv\"; label = \"应用\";      width = 8;  fixed_width = true; }"
          ": button     { key = \"btn_fit_kw\";    label = \"自动配功率\";width = 12; fixed_width = true; }"
          "}"
          "}"
          "pv_str_cab_bar : boxed_row {"
          "label = \"直流电缆算量、通道排线与压降校核 (点击右侧按钮展开详细计算书)\";"
          ": text {"
          "key = \"txt_cab_brief\";"
          "label = \"自带线 +300/-300mm | 1x4mm2(70℃) | 贴邻45mm | 跳线预估 0处/0.0m\";"
          "width = 62;"
          "}"
          ": button {"
          "key = \"btn_cab_calc\";"
          "label = \"电缆算量与压降计算书...\";"
          "width = 24;"
          "fixed_width = true;"
          "}"
          "}"
          "pv_str_opts : boxed_column {"
          "label = \"编号、逆变器排布与出图选项\";"
          ": row {"
          ": popup_list { key = \"pop_id_mode\"; label = \"组串编号:\";   edit_width = 22; }"
          ": edit_box   { key = \"ed_str_pre\";  label = \"全局起始号:\"; edit_width = 9; edit_limit = 24; }"
          ": popup_list { key = \"pop_inv_dir\"; label = \"逆变器并排:\"; edit_width = 16; }"
          "}"
          ": row {"
          ": popup_list { key = \"pop_hr_mode\";  label = \"汇流线:\"; edit_width = 20; }"
          ": toggle     { key = \"tg_place_inv\"; label = \"布置逆变器图标\"; value = \"1\"; width = 20; }"
          ": toggle     { key = \"tg_show_hr\";   label = \"显示组串汇流线\"; value = \"1\"; width = 22; }"
          "}"
          ": row {"
          ": toggle { key = \"tg_inv_auto\";  label = \"点第1台后其余自动排齐\"; value = \"1\"; width = 26; }"
          ": toggle { key = \"tg_clear_str\"; label = \"重排前清除本区旧逆变器及接线\"; value = \"1\"; width = 32; }"
          ": toggle { key = \"tg_area_note\"; label = \"绘制装机概览框\"; value = \"1\"; width = 22; }"
          "}"
          ": text {"
          "key = \"txt_str_opts\";"
          "label = \"当前勾选: [√]布置逆变器  [√]正负双线沿通道  [√]自动排齐  [√]清除旧接线  [√]概览框\";"
          "width = 88;"
          "}"
          "}"
          "pv_str_btns : row {"
          ": spacer { width = 22; }"
          ": button { key = \"btn_ok\";     label = \"确定并生成接线\"; width = 18; fixed_width = true; }"
          ": spacer { width = 3; }"
          ": button { key = \"btn_cancel\"; label = \"取消\";           width = 12; fixed_width = true; is_cancel = true; }"
          ": spacer { width = 22; }"
          "}"
          "pv_string_dlg_s : dialog {"
          "label = \"光伏组串与逆变器配置 (PVSTRING - 紧凑小屏)\";"
          ": pv_size_bar {}"
          ": pv_str_top {}"
          ": pv_str_inv_cfg {}"
          ": boxed_column {"
          "label = \"逆变器配置清单 (改好各台容量后点右侧“按容量配组件”)\";"
          ": row {"
          ": list_box { key = \"inv_list\"; width = 64; height = 4; fixed_width_font = true; }"
          ": pv_str_inv_btns {}"
          "}"
          ": row {"
          ": text   { key = \"txt_inv_tot\"; label = \"合计\"; width = 58; }"
          ": toggle { key = \"tg_tune_len\"; label = \"跨机微调串长(±2块)\"; value = \"1\"; width = 22; }"
          "}"
          "}"
          ": pv_str_edit {}"
          ": pv_str_cab_bar {}"
          ": pv_str_opts {}"
          ": text { key = \"str_status\"; label = \"提示: 逆变器参数已自动匹配，可直接修改各台容量后点击「按容量配组件」。\"; width = 82; }"
          ": pv_str_btns {}"
          "}"
          "pv_string_dlg : dialog {"
          "label = \"光伏自动组串与逆变器配置 (PVSTRING)\";"
          ": pv_size_bar {}"
          ": pv_str_top {}"
          ": pv_str_inv_cfg {}"
          ": boxed_column {"
          "label = \"逆变器配置清单 (选中行改好各台容量后，点右侧“按容量配组件”自动均衡容配比)\";"
          ": row {"
          ": list_box { key = \"inv_list\"; width = 76; height = 6; fixed_width_font = true; }"
          ": pv_str_inv_btns {}"
          "}"
          ": row {"
          ": text   { key = \"txt_inv_tot\"; label = \"合计\"; width = 64; }"
          ": toggle { key = \"tg_tune_len\"; label = \"跨机微调串长(±2块)\"; value = \"1\"; width = 22; }"
          "}"
          "}"
          ": pv_str_edit {}"
          ": pv_str_cab_bar {}"
          ": pv_str_opts {}"
          ": text { key = \"str_status\"; label = \"提示: 修改下方各台容量后，点击「按容量配组件」自动均衡分配组件数。\"; width = 88; }"
          ": pv_str_btns {}"
          "}"
          "pv_string_dlg_l : dialog {"
          "label = \"光伏自动组串与逆变器配置 (PVSTRING - 宽屏大屏)\";"
          ": pv_size_bar {}"
          ": pv_str_top {}"
          ": pv_str_inv_cfg {}"
          ": boxed_column {"
          "label = \"逆变器配置清单 (宽屏视图 - 改好各台容量后点右侧“按容量配组件”)\";"
          ": row {"
          ": list_box { key = \"inv_list\"; width = 94; height = 10; fixed_width_font = true; }"
          ": pv_str_inv_btns {}"
          "}"
          ": row {"
          ": text   { key = \"txt_inv_tot\"; label = \"合计\"; width = 82; }"
          ": toggle { key = \"tg_tune_len\"; label = \"跨机微调串长(±2块)\"; value = \"1\"; width = 22; }"
          "}"
          "}"
          ": pv_str_edit {}"
          ": pv_str_cab_bar {}"
          ": pv_str_opts {}"
          ": text { key = \"str_status\"; label = \"提示: 修改下方各台容量后，点击「按容量配组件」自动均衡分配组件数。\"; width = 106; }"
          ": pv_str_btns {}"
          "}"
          "pv_calc_top_bar : row {"
          ": popup_list { key = \"pop_dlg_size\"; label = \"窗口尺寸:\"; edit_width = 16; }"
          ": button     { key = \"btn_sz_down\";  label = \"缩小(-)\";   width = 9; fixed_width = true; }"
          ": button     { key = \"btn_sz_up\";    label = \"放大(+)\";   width = 9; fixed_width = true; }"
          ": text       { key = \"txt_calc_mode\"; label = \"模式: 试算预览\"; width = 36; }"
          "}"
          "pv_calc_params : boxed_column {"
          "label = \"算量、通道排线与压降校核参数 (修改后点「重新计算」即时更新过程)\";"
          ": row {"
          ": edit_box { key = \"ed_str_cpos\"; label = \"自带正极(mm):\"; edit_width = 6; edit_limit = 10; }"
          ": edit_box { key = \"ed_str_cneg\"; label = \"自带负极(mm):\"; edit_width = 6; edit_limit = 10; }"
          ": edit_box { key = \"ed_cab_bend\"; label = \"接头损耗(mm):\"; edit_width = 5; edit_limit = 10; }"
          ": edit_box { key = \"ed_min_jump\"; label = \"最小跳线(m):\";  edit_width = 5; edit_limit = 10; }"
          "}"
          ": row {"
          ": edit_box { key = \"ed_adj_add\";  label = \"紧邻换排(m):\";    edit_width = 5; edit_limit = 10; }"
          ": edit_box { key = \"ed_crs_add\";  label = \"跨通道余量(m):\";  edit_width = 5; edit_limit = 10; }"
          ": edit_box { key = \"ed_end_drop\"; label = \"端头返线(m/极):\"; edit_width = 5; edit_limit = 10; }"
          ": edit_box { key = \"ed_cab_k\";    label = \"采购余量系数:\";   edit_width = 5; edit_limit = 8; }"
          "}"
          ": row {"
          ": edit_box { key = \"ed_cab_area\"; label = \"电缆截面(mm2):\"; edit_width = 5; edit_limit = 8; }"
          ": edit_box { key = \"ed_cab_temp\"; label = \"导体温度(℃):\";   edit_width = 5; edit_limit = 8; }"
          ": edit_box { key = \"ed_mod_vmp\";  label = \"组件Vmp(V):\";    edit_width = 6; edit_limit = 10; }"
          ": edit_box { key = \"ed_mod_imp\";  label = \"组件Imp(A):\";    edit_width = 6; edit_limit = 10; }"
          "}"
          ": row {"
          ": edit_box { key = \"ed_pn_gap\";   label = \"正负贴邻距(mm):\"; edit_width = 5; edit_limit = 10; }"
          ": edit_box { key = \"ed_bnd_gap\";  label = \"线束间距(mm):\";   edit_width = 5; edit_limit = 10; }"
          ": edit_box { key = \"ed_ref_dist\"; label = \"试算单程距(m):\";  edit_width = 5; edit_limit = 10; }"
          ": toggle   { key = \"tg_neg_dash\"; label = \"负极线用虚线\";    value = \"1\"; width = 18; }"
          "}"
          "}"
          "pv_calc_btns : row {"
          ": button { key = \"btn_recalc\";  label = \"重新计算\";         width = 12; fixed_width = true; }"
          ": button { key = \"btn_exp_doc\"; label = \"导出计算书(.txt)\"; width = 18; fixed_width = true; }"
          ": button { key = \"btn_cad_tbl\"; label = \"生成CAD计算书表格\";width = 20; fixed_width = true; }"
          ": spacer { width = 2; }"
          ": button { key = \"btn_ok\";      label = \"确定保存参数\";     width = 15; fixed_width = true; }"
          ": button { key = \"btn_cancel\";  label = \"关闭\";             width = 10; fixed_width = true; is_cancel = true; }"
          "}"
          "pv_cable_calc_dlg_s : dialog {"
          "label = \"直流电缆算量与压降详细计算书 (紧凑小屏)\";"
          ": pv_calc_top_bar {}"
          ": pv_calc_params {}"
          ": boxed_column {"
          "label = \"详细计算公式、逐步演算过程与校核结论 (可上下滚动查看)\";"
          ": list_box { key = \"lst_calc_detail\"; width = 80; height = 10; fixed_width_font = true; }"
          "}"
          ": text { key = \"calc_status\"; label = \"提示: 可修改参数后点击「重新计算」，并导出文档或生成 CAD 表格。\"; width = 82; }"
          ": pv_calc_btns {}"
          "}"
          "pv_cable_calc_dlg : dialog {"
          "label = \"光伏直流电缆算量、压降校核与桥架选型详细计算书\";"
          ": pv_calc_top_bar {}"
          ": pv_calc_params {}"
          ": boxed_column {"
          "label = \"详细计算公式、逐步演算过程与校核结论 (可上下滚动查看)\";"
          ": list_box { key = \"lst_calc_detail\"; width = 94; height = 15; fixed_width_font = true; }"
          "}"
          ": text { key = \"calc_status\"; label = \"提示: 可修改参数后点击「重新计算」，并导出文档或生成 CAD 计算书表格。\"; width = 94; }"
          ": pv_calc_btns {}"
          "}"
          "pv_cable_calc_dlg_l : dialog {"
          "label = \"光伏直流电缆算量、压降校核与桥架选型详细计算书 (宽屏大屏)\";"
          ": pv_calc_top_bar {}"
          ": pv_calc_params {}"
          ": boxed_column {"
          "label = \"详细计算公式、逐步演算过程与校核结论 (宽屏完整视图)\";"
          ": list_box { key = \"lst_calc_detail\"; width = 114; height = 22; fixed_width_font = true; }"
          "}"
          ": text { key = \"calc_status\"; label = \"提示: 可修改参数后点击「重新计算」，并导出文档或生成 CAD 计算书表格。\"; width = 114; }"
          ": pv_calc_btns {}"
          "}"
         )
        (write-line line fp)
      )
      (close fp)
      filepath
    )
  )
)

(defun pv:load-dcl (/ id tmp-file)
  (setq id -1
        tmp-file (pv:get-temp-dcl-path))
  (if (pv:write-win-zh-dcl tmp-file)
    (setq id (load_dialog tmp-file))
  )
  id
)


;;; ============================================================================
;;; 逆变器自动选型算法（方案 A: 前面优先同档主力满配，尾台按剩余容量自动降档）
;;; ============================================================================

;; 查询某功率档位对应的典型最大组串接入数
(defun pv:catalog-max-str (kw / found it)
  (setq found nil)
  (foreach it *PV-INV-CATALOG*
    (if (and (null found) (>= (car it) (- kw 1e-4)))
      (setq found (cdr it))
    )
  )
  (if found found (max 2 (fix (+ (/ kw 8.0) 0.5))))
)

;; 根据单台直流功率 (kWp) 与目标容配比，从常用档位挑选最贴合的额定交流功率 (kW)
(defun pv:pick-best-kw (dc-kwp dc-ac-target / max-ratio best-kw best-diff kw ratio diff)
  (if (<= dc-kwp 1e-4)
    10.0
    (progn
      (setq max-ratio (max 1.30 (+ dc-ac-target 0.15))
            best-kw   nil
            best-diff 1e9)
      (foreach it *PV-INV-CATALOG*
        (setq kw    (car it)
              ratio (/ dc-kwp kw)
              diff  (abs (- ratio dc-ac-target)))
        (if (and (<= ratio max-ratio) (< diff best-diff))
          (setq best-kw kw best-diff diff)
        )
      )
      (if best-kw best-kw (car (last *PV-INV-CATALOG*)))
    )
  )
)

;; 若单台接入串数超过所选档位的典型最大接入串数，向上匹配最小可容纳档位
(defun pv:ensure-kw-for-strings (kw str-cnt / res it)
  (setq res kw)
  (if (> str-cnt (pv:catalog-max-str res))
    (foreach it *PV-INV-CATALOG*
      (if (and (> str-cnt (pv:catalog-max-str res))
               (>= (car it) res)
               (>= (cdr it) str-cnt))
        (setq res (car it))
      )
    )
  )
  res
)

;; 方案 A 自动逆变器配置：返回 ((inv-name inv-kw str-cnt) ...)
(defun pv:auto-size-inverters (all-strs mod-wp dc-ac-target max-str-limit main-kw inv-start-name
                               / parsed-inv str-kwps total-str total-kwp avg-kwp
                                 use-main-kw eff-max-str kw1 max-dc-per-main
                                 rem-kwps packed grp-cnt grp-dc
                                 num-grps k grp plan g-cnt g-dc g-kw)
  (if (or (null all-strs) (= (length all-strs) 0))
    nil
    (progn
      (setq parsed-inv (pv:parse-id (if (and inv-start-name (> (strlen (pv:trim inv-start-name)) 0))
                                      (pv:trim inv-start-name)
                                      "1#INV"))
            str-kwps   (mapcar '(lambda (s) (/ (* (length s) mod-wp) 1000.0)) all-strs)
            total-str  (length all-strs)
            total-kwp  0.0)
      (foreach v str-kwps (setq total-kwp (+ total-kwp v)))
      (setq avg-kwp (/ total-kwp total-str))

      ;; 情况 1: 用户未指定主力机型 (main-kw <= 0)，且全部组串可由单台逆变器承接
      (if (and (<= main-kw 0.0)
               (or (<= max-str-limit 0) (<= total-str max-str-limit))
               (<= total-kwp (* (car (last *PV-INV-CATALOG*)) (max 1.30 (+ dc-ac-target 0.12))))
               (<= total-str (cdr (last *PV-INV-CATALOG*))))
        (progn
          (setq kw1 (pv:pick-best-kw total-kwp dc-ac-target))
          (if (<= max-str-limit 0)
            (setq kw1 (pv:ensure-kw-for-strings kw1 total-str))
          )
          (list (list (pv:format-id parsed-inv 0) kw1 total-str))
        )
        ;; 情况 2: 需要多台或用户指定了主力机型 -> 方案 A（主力满配 + 尾台自动降档）
        (progn
          (if (> main-kw 0.0)
            (setq use-main-kw main-kw
                  eff-max-str (if (> max-str-limit 0) max-str-limit (pv:catalog-max-str main-kw)))
            (if (> max-str-limit 0)
              (setq use-main-kw (pv:pick-best-kw (* avg-kwp max-str-limit) dc-ac-target)
                    eff-max-str max-str-limit)
              (progn
                (setq use-main-kw (cond ((<= total-kwp 900.0) 110.0)
                                        ((<= total-kwp 2000.0) 150.0)
                                        (T 320.0))
                      eff-max-str (pv:catalog-max-str use-main-kw))
              )
            )
          )
          (if (< eff-max-str 1) (setq eff-max-str 1))
          (setq max-dc-per-main (* use-main-kw (+ dc-ac-target (if (> main-kw 0.0) 0.12 0.15)))
                rem-kwps        str-kwps
                packed          nil)

          (while rem-kwps
            (setq grp-cnt 0 grp-dc 0.0)
            (while (and rem-kwps
                        (or (= grp-cnt 0)
                            (and (< grp-cnt eff-max-str)
                                 (<= (+ grp-dc (car rem-kwps)) max-dc-per-main))))
              (setq grp-cnt  (1+ grp-cnt)
                    grp-dc   (+ grp-dc (car rem-kwps))
                    rem-kwps (cdr rem-kwps))
            )
            (setq packed (cons (list grp-cnt grp-dc) packed))
          )
          (setq packed   (reverse packed)
                num-grps (length packed)
                plan     nil
                k        0)

          (while (< k num-grps)
            (setq grp   (nth k packed)
                  g-cnt (car grp)
                  g-dc  (cadr grp))
            (if (< k (1- num-grps))
              ;; 前面各台保持主力机型一致
              (setq g-kw use-main-kw)
              ;; 尾台（或唯一 1 台）：按剩余直流功率自动降档；若已非常接近主力机型则保持同型
              (if (and (> num-grps 1)
                       (>= (/ g-dc use-main-kw) (- dc-ac-target 0.12))
                       (<= (/ g-dc use-main-kw) (+ dc-ac-target 0.15)))
                (setq g-kw use-main-kw)
                (progn
                  (setq g-kw (pv:pick-best-kw g-dc dc-ac-target))
                  (if (<= max-str-limit 0)
                    (setq g-kw (pv:ensure-kw-for-strings g-kw g-cnt))
                  )
                )
              )
            )
            (setq plan (cons (list (pv:format-id parsed-inv k) g-kw g-cnt) plan)
                  k    (1+ k))
          )
          (reverse plan)
        )
      )
    )
  )
)

;; 按逆变器计划 ((name kw str-cnt) ...) 顺序切分 all-strs -> 返回与计划等长的组串分组列表
(defun pv:slice-strings-by-plan (all-strs plan / rem-lst groups it cnt grp)
  (setq rem-lst all-strs groups nil)
  (foreach it plan
    (setq cnt (nth 2 it) grp nil)
    (while (and (> cnt 0) rem-lst)
      (setq grp     (cons (car rem-lst) grp)
            rem-lst (cdr rem-lst)
            cnt     (1- cnt))
    )
    (setq groups (cons (reverse grp) groups))
  )
  (reverse groups)
)

;; 内部辅助: 计算一组 (kw sc len-mods) 的容配比极差与目标偏差代价
(defun pv:eval-cap-balance (kws mods-vec mod-wp total-mods / m tot-kw r-tgt min-r max-r sq-err i kw r used v)
  (setq m (length kws) tot-kw 0.0 used 0)
  (foreach kw kws (setq tot-kw (+ tot-kw kw)))
  (foreach v mods-vec (setq used (+ used v)))
  (setq r-tgt  (if (> tot-kw 1e-4) (/ (/ (* total-mods mod-wp) 1000.0) tot-kw) 1.0)
        min-r  1e30
        max-r  -1e30
        sq-err 0.0
        i      0)
  (while (< i m)
    (setq kw (nth i kws)
          r  (if (> kw 1e-4) (/ (/ (* (nth i mods-vec) mod-wp) 1000.0) kw) 0.0)
          sq-err (+ sq-err (* (- r r-tgt) (- r r-tgt))))
    (if (< r min-r) (setq min-r r))
    (if (> r max-r) (setq max-r r))
    (setq i (1+ i))
  )
  (list (- max-r min-r) sq-err (- total-mods used))
)

;; 模式 1: 锁定当前各台逆变器容量，保持统一每串块数，按容量比例分配全部组串（最小化各台容配比差异）
;; 返回: 更新后的 inv-plan ((name kw sc) ...)
(defun pv:allocate-strings-by-cap (inv-plan all-strs max-str-limit
                                   / m tot-str tot-kw cap kws scs assigned i it kw
                                     best-i best-score sc score improved pass a b ra rb
                                     ra2 rb2 spread1 spread2 new-plan)
  (setq m (length inv-plan) tot-str (length all-strs))
  (if (or (= m 0) (= tot-str 0))
    inv-plan
    (progn
      (setq tot-kw 0.0
            cap    (if (> max-str-limit 0) max-str-limit 9999)
            kws    (mapcar '(lambda (it) (max 0.1 (nth 1 it))) inv-plan)
            scs    nil)
      (foreach kw kws (setq tot-kw (+ tot-kw kw)))
      ;; Sainte-Lague / Webster 逐串分配：最小化各台 (sc / kw) 相对极差，对小容量机型更公平
      (setq i 0 assigned 0)
      (while (< i m)
        (setq scs (cons 0 scs) i (1+ i))
      )
      ;; 若总串数 >= 台数，优先保底每台至少 1 串
      (if (>= tot-str m)
        (progn
          (setq i 0)
          (while (< i m)
            (setq scs (pv:replace-nth scs i 1)
                  assigned (1+ assigned)
                  i (1+ i))
          )
        )
      )
      (while (< assigned tot-str)
        (setq best-i nil best-score 1e30 i 0)
        (while (< i m)
          (setq sc (nth i scs))
          (if (< sc cap)
            (progn
              (setq score (/ (+ sc 0.5) (nth i kws)))
              (if (< score best-score)
                (setq best-score score best-i i)
              )
            )
          )
          (setq i (1+ i))
        )
        ;; 若所有台都触及 cap，则放宽上限保证总串数一致
        (if (null best-i)
          (progn
            (setq best-i 0 best-score 1e30 i 0)
            (while (< i m)
              (setq score (/ (+ (nth i scs) 0.5) (nth i kws)))
              (if (< score best-score) (setq best-score score best-i i))
              (setq i (1+ i))
            )
          )
        )
        (setq scs (pv:replace-nth scs best-i (1+ (nth best-i scs)))
              assigned (1+ assigned))
      )
      ;; 2-opt 成对微调：若转移 1 串能进一步降低容配比极差则交换
      (setq improved T pass 0)
      (while (and improved (< pass 6))
        (setq improved nil pass (1+ pass) a 0)
        (while (< a m)
          (setq b 0)
          (while (< b m)
            (if (and (/= a b) (> (nth a scs) 1) (< (nth b scs) cap))
              (progn
                (setq ra  (/ (float (nth a scs)) (nth a kws))
                      rb  (/ (float (nth b scs)) (nth b kws))
                      ra2 (/ (float (1- (nth a scs))) (nth a kws))
                      rb2 (/ (float (1+ (nth b scs))) (nth b kws))
                      spread1 (abs (- ra rb))
                      spread2 (abs (- ra2 rb2)))
                (if (< (+ spread2 1e-6) spread1)
                  (setq scs (pv:replace-nth scs a (1- (nth a scs)))
                        scs (pv:replace-nth scs b (1+ (nth b scs)))
                        improved T)
                )
              )
            )
            (setq b (1+ b))
          )
          (setq a (1+ a))
        )
      )
      (setq new-plan nil i 0)
      (while (< i m)
        (setq it (nth i inv-plan)
              new-plan (cons (list (nth 0 it) (nth 1 it) (nth i scs)) new-plan)
              i (1+ i))
      )
      (reverse new-plan)
    )
  )
)

;; 模式 2: 锁定各台逆变器容量，允许在 [基准串长-2, 基准串长+2] 内跨逆变器独立优选每串块数（极速剪枝版）
;; 同台逆变器内全部组串保持相同块数（杜绝并联失配），不同容量逆变器自动匹配组件总数使容配比极差最小
;; 返回: (list new-inv-plan size-list rem-cnt capped-p)
(defun pv:allocate-modules-by-cap (inv-plan total-mods base-str-n mod-wp max-str-limit keep-rem-p
                                   / m tot-kw cap min-l max-l kws cands-list chosen-list capped-p
                                     i kw tgt-mods raw-cands cands l s1 s2 s c-item
                                     used cur-cost eval-choice cur-m cur-ma cur-mb
                                     iter best-move best-cost cand new-ch new-used nc
                                     improved pass a b ca cb top-a top-b take-n
                                     rem-m extra-i best-r r sc-a new-plan size-list k it)
  (setq m (length inv-plan) capped-p nil)
  (if (or (= m 0) (< total-mods 2))
    (list inv-plan nil total-mods nil)
    (progn
      (setq tot-kw 0.0
            cap    (if (> max-str-limit 0) max-str-limit 9999)
            min-l  (max 2 (- base-str-n 2))
            max-l  (+ base-str-n 2)
            kws    (mapcar '(lambda (it) (max 0.1 (nth 1 it))) inv-plan))
      (foreach kw kws (setq tot-kw (+ tot-kw kw)))

      ;; 综合代价函数: 兼顾高组件利用率(低余量)与极小容配比极差（100% 标准 lambda，避免 mapcar 'caddr）
      (defun eval-choice (ch-lst / mvec ev lpen it)
        (setq mvec (mapcar '(lambda (x) (nth 2 x)) ch-lst)
              ev   (pv:eval-cap-balance kws mvec mod-wp total-mods)
              lpen 0.0)
        (foreach it ch-lst
          (setq lpen (+ lpen (* 0.0004 (abs (- (nth 1 it) base-str-n)))))
        )
        (+ (* 1.8 (nth 0 ev))
           (* 1.5 (nth 1 ev))
           (* 4.5 (/ (float (max 0 (nth 2 ev))) (max 1.0 (float total-mods))))
           lpen)
      )

      (defun take-n (lst n / res cnt)
        (setq res nil cnt 0)
        (while (and lst (< cnt n))
          (setq res (cons (car lst) res)
                lst (cdr lst)
                cnt (1+ cnt))
        )
        (reverse res)
      )

      ;; 1. 为每台逆变器构建精简候选集（按贴近目标块数排序，仅保留前 6 个候选，确保瞬间完成绝不卡顿）
      (setq cands-list nil chosen-list nil i 0)
      (while (< i m)
        (setq kw        (nth i kws)
              tgt-mods  (* (float total-mods) (/ kw tot-kw))
              raw-cands nil
              l         min-l)
        (if (and (> max-str-limit 0) (> (/ tgt-mods (float base-str-n)) (+ max-str-limit 0.5)))
          (setq capped-p T)
        )
        (while (<= l max-l)
          (setq s1 (max 1 (min cap (fix (/ tgt-mods l))))
                s2 (max 1 (min cap (1+ s1))))
          (foreach s (list s1 s2)
            (setq c-item (list s l (* s l)))
            (if (not (member c-item raw-cands))
              (setq raw-cands (cons c-item raw-cands))
            )
          )
          (setq l (1+ l))
        )
        ;; 按 |mods - tgt-mods| 排序并剪枝保留前 6 个最贴合候选
        (setq raw-cands (pv:merge-sort raw-cands
                          '(lambda (c1 c2)
                             (< (+ (abs (- (nth 2 c1) tgt-mods)) (* 0.15 (abs (- (nth 1 c1) base-str-n))))
                                (+ (abs (- (nth 2 c2) tgt-mods)) (* 0.15 (abs (- (nth 1 c2) base-str-n)))))))
              cands     (take-n raw-cands 6))
        ;; 保底加入一个更小候选以便超额下调
        (setq c-item (list (max 1 (min cap (1- (fix (/ tgt-mods max-l))))) min-l
                           (* (max 1 (min cap (1- (fix (/ tgt-mods max-l))))) min-l)))
        (if (not (member c-item cands)) (setq cands (append cands (list c-item))))
        (setq cands-list  (cons cands cands-list)
              chosen-list (cons (car cands) chosen-list)
              i           (1+ i))
      )
      (setq cands-list  (reverse cands-list)
            chosen-list (reverse chosen-list))

      ;; 2. 若初始总块数超过 total-mods，逐步从使容配比最均衡的那台下调
      (setq used 0)
      (foreach c-item chosen-list (setq used (+ used (nth 2 c-item))))
      (setq iter 0)
      (while (and (> used total-mods) (< iter (* m 4)))
        (setq iter (1+ iter) best-move nil best-cost 1e30 i 0)
        (while (< i m)
          (setq cur-m (nth 2 (nth i chosen-list)))
          (foreach cand (nth i cands-list)
            (if (< (nth 2 cand) cur-m)
              (progn
                (setq new-ch (pv:replace-nth chosen-list i cand)
                      nc     (eval-choice new-ch))
                (if (< nc best-cost)
                  (setq best-cost nc best-move (list i cand))
                )
              )
            )
          )
          (setq i (1+ i))
        )
        (if best-move
          (progn
            (setq chosen-list (pv:replace-nth chosen-list (car best-move) (cadr best-move))
                  used 0)
            (foreach c-item chosen-list (setq used (+ used (nth 2 c-item))))
          )
          (setq iter 999)
        )
      )

      ;; 3. 轻量坐标下降（最多 2 轮）+ 1 轮极速成对微调（仅取每台前 4 候选，总评估 <= 240 次，<5ms）
      (setq cur-cost (eval-choice chosen-list)
            improved T
            pass     0)
      (while (and improved (< pass 2))
        (setq improved nil pass (1+ pass) i 0)
        (while (< i m)
          (setq cur-m (nth 2 (nth i chosen-list)))
          (foreach cand (nth i cands-list)
            (setq new-used (+ (- used cur-m) (nth 2 cand)))
            (if (<= new-used total-mods)
              (progn
                (setq new-ch (pv:replace-nth chosen-list i cand)
                      nc     (eval-choice new-ch))
                (if (< (+ nc 1e-6) cur-cost)
                  (setq chosen-list new-ch
                        used        new-used
                        cur-cost    nc
                        cur-m       (nth 2 cand)
                        improved    T)
                )
              )
            )
          )
          (setq i (1+ i))
        )
      )
      (if (and (> m 1) (<= m 6))
        (progn
          (setq a 0)
          (while (< a m)
            (setq b (1+ a)
                  top-a (take-n (nth a cands-list) 4))
            (while (< b m)
              (setq top-b  (take-n (nth b cands-list) 4)
                    cur-ma (nth 2 (nth a chosen-list))
                    cur-mb (nth 2 (nth b chosen-list)))
              (foreach ca top-a
                (foreach cb top-b
                  (setq new-used (+ (- used cur-ma cur-mb) (nth 2 ca) (nth 2 cb)))
                  (if (<= new-used total-mods)
                    (progn
                      (setq new-ch (pv:replace-nth (pv:replace-nth chosen-list a ca) b cb)
                            nc     (eval-choice new-ch))
                      (if (< (+ nc 1e-6) cur-cost)
                        (setq chosen-list new-ch
                              used        new-used
                              cur-cost    nc
                              cur-ma      (nth 2 ca)
                              cur-mb      (nth 2 cb))
                      )
                    )
                  )
                )
              )
              (setq b (1+ b))
            )
            (setq a (1+ a))
          )
        )
      )

      ;; 4. 组装 new-plan 与精确 size-list；若勾选“余量成串”且仍有余块，把余量串归入容配比最低的一台
      (setq rem-m (- total-mods used)
            extra-i nil)
      (if (and keep-rem-p (> rem-m 0))
        (progn
          (setq best-r 1e30 i 0)
          (while (< i m)
            (setq r (/ (float (nth 2 (nth i chosen-list))) (nth i kws)))
            (if (< r best-r) (setq best-r r extra-i i))
            (setq i (1+ i))
          )
        )
      )

      (setq new-plan nil size-list nil i 0)
      (while (< i m)
        (setq it     (nth i inv-plan)
              c-item (nth i chosen-list)
              sc-a   (nth 0 c-item)
              l      (nth 1 c-item)
              k      0)
        (while (< k sc-a)
          (setq size-list (cons l size-list) k (1+ k))
        )
        (if (and extra-i (= i extra-i))
          (setq size-list (cons rem-m size-list)
                sc-a      (1+ sc-a)
                rem-m     0)
        )
        (setq new-plan (cons (list (nth 0 it) (nth 1 it) sc-a) new-plan)
              i (1+ i))
      )
      (list (reverse new-plan) (reverse size-list) rem-m capped-p)
    )
  )
)


;;; ============================================================================
;;; DCL 动态矢量排布例图绘制引擎（纯 vector_image / fill_image）
;;; ============================================================================

(defun pv:img-clamp (v lo hi)
  (max lo (min hi (fix (+ v 0.5))))
)

(defun pv:img-line (x1 y1 x2 y2 col w h)
  (vector_image
    (pv:img-clamp x1 0 (1- w))
    (pv:img-clamp y1 0 (1- h))
    (pv:img-clamp x2 0 (1- w))
    (pv:img-clamp y2 0 (1- h))
    col
  )
)

(defun pv:img-fill (x1 y1 x2 y2 col w h / ix1 iy1 ix2 iy2 bw bh)
  (setq ix1 (pv:img-clamp x1 0 (1- w))
        iy1 (pv:img-clamp y1 0 (1- h))
        ix2 (pv:img-clamp x2 0 (1- w))
        iy2 (pv:img-clamp y2 0 (1- h))
        bw  (max 1 (- ix2 ix1))
        bh  (max 1 (- iy2 iy1)))
  (fill_image ix1 iy1 bw bh col)
)

(defun pv:img-rect (x1 y1 x2 y2 col w h)
  (pv:img-line x1 y1 x2 y1 col w h)
  (pv:img-line x2 y1 x2 y2 col w h)
  (pv:img-line x2 y2 x1 y2 col w h)
  (pv:img-line x1 y2 x1 y1 col w h)
)

;; 解析可选通道间隔个数：留空或 0 返回 0（不设通道），正整数返回该数，非法返回 nil
(defun pv:parse-optional-ch-n (s / trimmed v)
  (setq trimmed (pv:trim s))
  (if (= trimmed "")
    0
    (progn
      (setq v (pv:parse-int trimmed))
      (if (and v (>= v 0)) v nil)
    )
  )
)

;; 绘制 PVARRAY 实时排列例图（支持横/竖独立通道与边界安全退距示意）
(defun pv:draw-array-preview (tile-key mod-l mod-w orient tilt
                              gap-x ch-x-n ch-x-w gap-y ch-y-n ch-y-w bound-clr
                              / w h tilt-rad dx dy has-ch-x has-ch-y
                                show-cx show-cy n-rows n-cols
                                vis-gx vis-gy vis-chx vis-chy
                                col-xs row-ys c r cur tot-u tot-v
                                bpad ml mr mt mb avail-w avail-h sc ox oy
                                x0 y0 x1 y1 arr-x0 arr-y0 arr-x1 arr-y1
                                chx0 chx1 chy0 chy1 mid hx hy g1a g1b g2a g2b)
  (setq w (dimx_tile tile-key)
        h (dimy_tile tile-key))
  (if (and (> w 10) (> h 10))
    (progn
      (start_image tile-key)
      ;; 黑色底图 + 深灰边框
      (fill_image 0 0 w h 0)
      (pv:img-rect 0 0 (1- w) (1- h) 8 w h)

      (setq tilt-rad (* (max 0.0 (min 84.0 tilt)) (/ pi 180.0)))
      (if (= orient "V")
        (setq dx (max 100.0 mod-w)
              dy (max 100.0 (* mod-l (cos tilt-rad))))
        (setq dx (max 100.0 mod-l)
              dy (max 100.0 (* mod-w (cos tilt-rad))))
      )

      (setq has-ch-x (> ch-x-n 0)
            has-ch-y (> ch-y-n 0))

      ;; 例图展示每方向最多 3 块/组 x 2 组，确保横/竖通道或田字形交叉清晰可读
      (if has-ch-x
        (setq show-cx (max 1 (min ch-x-n 3))
              n-cols  (* 2 show-cx))
        (setq show-cx 0
              n-cols  (if (= orient "V") 5 3))
      )
      (if has-ch-y
        (setq show-cy (max 1 (min ch-y-n 3))
              n-rows  (* 2 show-cy))
        (setq show-cy 0
              n-rows  (if (= orient "V") 2 4))
      )

      ;; 将物理净距与通道宽映射为视觉清晰的比例间距
      (setq vis-gx  (if (<= gap-x 0.0) 0.0 (max (* 0.07 dx) (min (* 0.35 dx) gap-x)))
            vis-gy  (if (<= gap-y 0.0) 0.0 (max (* 0.07 dy) (min (* 0.35 dy) gap-y)))
            vis-chx (if (or (not has-ch-x) (<= ch-x-w 0.0))
                      vis-gx
                      (max (* 0.34 dx) (min (* 1.10 dx) ch-x-w)))
            vis-chy (if (or (not has-ch-y) (<= ch-y-w 0.0))
                      vis-gy
                      (max (* 0.34 dy) (min (* 1.10 dy) ch-y-w))))
      (if (and has-ch-x (> ch-x-w gap-x) (< vis-chx (+ vis-gx (* 0.22 dx))))
        (setq vis-chx (+ vis-gx (* 0.22 dx)))
      )
      (if (and has-ch-y (> ch-y-w gap-y) (< vis-chy (+ vis-gy (* 0.22 dy))))
        (setq vis-chy (+ vis-gy (* 0.22 dy)))
      )

      ;; 计算每列 X 区间与每行 Y 区间
      (setq col-xs nil cur 0.0 c 0)
      (while (< c n-cols)
        (setq col-xs (cons (list cur (+ cur dx)) col-xs)
              cur    (+ cur dx))
        (if (< (1+ c) n-cols)
          (setq cur (+ cur (if (and has-ch-x (= (1+ c) show-cx)) vis-chx vis-gx)))
        )
        (setq c (1+ c))
      )
      (setq col-xs (reverse col-xs) tot-u cur)

      (setq row-ys nil cur 0.0 r 0)
      (while (< r n-rows)
        (setq row-ys (cons (list cur (+ cur dy)) row-ys)
              cur    (+ cur dy))
        (if (< (1+ r) n-rows)
          (setq cur (+ cur (if (and has-ch-y (= (1+ r) show-cy)) vis-chy vis-gy)))
        )
        (setq r (1+ r))
      )
      (setq row-ys (reverse row-ys) tot-v cur)

      ;; 等比缩放并居中到画布内（为边界框退距与分组括号预留边距）
      (setq bpad    (if (<= bound-clr 0.0) 2 (max 5 (min 12 (fix (+ (/ bound-clr 100.0) 4.0)))))
            ml      (+ 16 bpad)
            mr      (+ 10 bpad)
            mt      (+ 14 bpad)
            mb      (+ 10 bpad)
            avail-w (max 20 (- w ml mr))
            avail-h (max 20 (- h mt mb))
            sc      (min (/ (float avail-w) (max 1.0 tot-u))
                         (/ (float avail-h) (max 1.0 tot-v)))
            ox      (+ ml (/ (- avail-w (* tot-u sc)) 2.0))
            oy      (+ mt (/ (- avail-h (* tot-v sc)) 2.0))
            arr-x0  ox
            arr-y0  oy
            arr-x1  (+ ox (* tot-u sc))
            arr-y1  (+ oy (* tot-v sc))
            chx0    (if has-ch-x (+ ox (* (cadr (nth (1- show-cx) col-xs)) sc)) arr-x1)
            chx1    (if has-ch-x (+ ox (* (car  (nth show-cx col-xs)) sc)) arr-x1)
            chy0    (if has-ch-y (+ oy (* (cadr (nth (1- show-cy) row-ys)) sc)) arr-y1)
            chy1    (if has-ch-y (+ oy (* (car  (nth show-cy row-ys)) sc)) arr-y1))

      ;; 0. 绿色屋面外边界框（直观体现至边界退距）
      (pv:img-rect (- arr-x0 bpad) (- arr-y0 bpad) (+ arr-x1 bpad) (+ arr-y1 bpad) 3 w h)

      ;; 1A. 若设置了竖向通道：绘制水平贯穿通道带、竖向双向箭头与左侧绿色括号
      (if has-ch-y
        (progn
          (pv:img-line arr-x0 (+ chy0 1) arr-x1 (+ chy0 1) 30 w h)
          (pv:img-line arr-x0 (- chy1 1) arr-x1 (- chy1 1) 30 w h)
          (setq hx (+ arr-x0 8))
          (while (< (+ hx 6) arr-x1)
            (pv:img-line hx (+ chy0 2) (+ hx 5) (- chy1 2) 34 w h)
            (setq hx (+ hx 14))
          )
          ;; 若横向也有通道，把竖向箭头放在左半区中央避免与交叉点重叠
          (setq mid (if has-ch-x (/ (+ arr-x0 chx0) 2.0) (/ (+ arr-x0 arr-x1) 2.0)))
          (pv:img-line mid (+ chy0 1) mid (- chy1 1) 2 w h)
          (pv:img-line mid (+ chy0 1) (- mid 4) (+ chy0 5) 2 w h)
          (pv:img-line mid (+ chy0 1) (+ mid 4) (+ chy0 5) 2 w h)
          (pv:img-line mid (- chy1 1) (- mid 4) (- chy1 5) 2 w h)
          (pv:img-line mid (- chy1 1) (+ mid 4) (- chy1 5) 2 w h)
          ;; 左侧绿色分组括号
          (setq g1a (+ oy (* (car  (nth 0 row-ys)) sc))
                g1b (+ oy (* (cadr (nth (1- show-cy) row-ys)) sc))
                g2a (+ oy (* (car  (nth show-cy row-ys)) sc))
                g2b (+ oy (* (cadr (nth (1- n-rows) row-ys)) sc)))
          (pv:img-line (- arr-x0 bpad 7) g1a (- arr-x0 bpad 7) g1b 3 w h)
          (pv:img-line (- arr-x0 bpad 7) g1a (- arr-x0 bpad 3) g1a 3 w h)
          (pv:img-line (- arr-x0 bpad 7) g1b (- arr-x0 bpad 3) g1b 3 w h)
          (pv:img-line (- arr-x0 bpad 7) g2a (- arr-x0 bpad 7) g2b 3 w h)
          (pv:img-line (- arr-x0 bpad 7) g2a (- arr-x0 bpad 3) g2a 3 w h)
          (pv:img-line (- arr-x0 bpad 7) g2b (- arr-x0 bpad 3) g2b 3 w h)
        )
      )

      ;; 1B. 若设置了横向通道：绘制垂直贯穿通道带、横向双向箭头与顶部绿色括号
      (if has-ch-x
        (progn
          (pv:img-line (+ chx0 1) arr-y0 (+ chx0 1) arr-y1 30 w h)
          (pv:img-line (- chx1 1) arr-y0 (- chx1 1) arr-y1 30 w h)
          (setq hy (+ arr-y0 8))
          (while (< (+ hy 6) arr-y1)
            (pv:img-line (+ chx0 2) hy (- chx1 2) (+ hy 5) 34 w h)
            (setq hy (+ hy 14))
          )
          ;; 若竖向也有通道，把横向箭头放在上半区中央避免与交叉点重叠
          (setq mid (if has-ch-y (/ (+ arr-y0 chy0) 2.0) (/ (+ arr-y0 arr-y1) 2.0)))
          (pv:img-line (+ chx0 1) mid (- chx1 1) mid 2 w h)
          (pv:img-line (+ chx0 1) mid (+ chx0 5) (- mid 4) 2 w h)
          (pv:img-line (+ chx0 1) mid (+ chx0 5) (+ mid 4) 2 w h)
          (pv:img-line (- chx1 1) mid (- chx1 5) (- mid 4) 2 w h)
          (pv:img-line (- chx1 1) mid (- chx1 5) (+ mid 4) 2 w h)
          ;; 顶部绿色分组括号
          (setq g1a (+ ox (* (car  (nth 0 col-xs)) sc))
                g1b (+ ox (* (cadr (nth (1- show-cx) col-xs)) sc))
                g2a (+ ox (* (car  (nth show-cx col-xs)) sc))
                g2b (+ ox (* (cadr (nth (1- n-cols) col-xs)) sc)))
          (pv:img-line g1a (- arr-y0 bpad 6) g1b (- arr-y0 bpad 6) 3 w h)
          (pv:img-line g1a (- arr-y0 bpad 6) g1a (- arr-y0 bpad 2) 3 w h)
          (pv:img-line g1b (- arr-y0 bpad 6) g1b (- arr-y0 bpad 2) 3 w h)
          (pv:img-line g2a (- arr-y0 bpad 6) g2b (- arr-y0 bpad 6) 3 w h)
          (pv:img-line g2a (- arr-y0 bpad 6) g2a (- arr-y0 bpad 2) 3 w h)
          (pv:img-line g2b (- arr-y0 bpad 6) g2b (- arr-y0 bpad 2) 3 w h)
        )
      )

      ;; 2. 逐块绘制光伏组件（深蓝底 + 青色外框 + 半片中线）
      (foreach ry row-ys
        (setq y0 (+ oy (* (car ry) sc))
              y1 (+ oy (* (cadr ry) sc)))
        (foreach cx col-xs
          (setq x0 (+ ox (* (car cx) sc))
                x1 (+ ox (* (cadr cx) sc)))
          (pv:img-fill (+ x0 1) (+ y0 1) (- x1 1) (- y1 1) 168 w h)
          (pv:img-rect x0 y0 x1 y1 4 w h)
          (if (>= dy dx)
            (pv:img-line (+ x0 2) (/ (+ y0 y1) 2.0) (- x1 2) (/ (+ y0 y1) 2.0) 140 w h)
            (pv:img-line (/ (+ x0 x1) 2.0) (+ y0 2) (/ (+ x0 x1) 2.0) (- y1 2) 140 w h)
          )
        )
      )

      (end_image)
    )
  )
)


;;; ============================================================================
;;; 2D 几何引擎：坐标旋转、多段线采样、点在多边形内、线段相交、矩形碰撞检测
;;; ============================================================================

;; 世界坐标 (x y) -> 屋面局部坐标 (u v)，旋转角 ang (弧度)
(defun pv:w2l (pt ang / c s x y)
  (setq c (cos ang) s (sin ang) x (car pt) y (cadr pt))
  (list (+ (* x c) (* y s))
        (+ (* (- x) s) (* y c)))
)

;; 屋面局部坐标 (u v) -> 世界坐标 (x y)
(defun pv:l2w (pt ang / c s u v)
  (setq c (cos ang) s (sin ang) u (car pt) v (cadr pt))
  (list (- (* u c) (* v s))
        (+ (* u s) (* v c)))
)

;; 将含凸度(bulge)的圆弧段离散采样为若干折点（不含终点）
(defun pv:sample-arc (p1 p2 bulge steps / dx dy c theta r half-t h cx cy a1 da k pts)
  (setq dx (- (car p2) (car p1))
        dy (- (cadr p2) (cadr p1))
        c  (sqrt (+ (* dx dx) (* dy dy))))
  (if (or (< c 1e-6) (< (abs bulge) 1e-6))
    (list p1)
    (progn
      (setq theta  (* 4.0 (atan bulge))
            half-t (/ theta 2.0)
            r      (/ c (* 2.0 (sin (abs half-t))))
            h      (* r (cos half-t))
            ;; bulge > 0 为逆时针，圆心在向量左侧 (+h)；bulge < 0 为顺时针 (-h)
            h      (if (< bulge 0.0) (- h) h)
            cx     (- (/ (+ (car p1) (car p2)) 2.0) (* (/ dy c) h))
            cy     (+ (/ (+ (cadr p1) (cadr p2)) 2.0) (* (/ dx c) h))
            a1     (angle (list cx cy) p1)
            da     (/ theta steps)
            pts    (list p1)
            k      1)
      (while (< k steps)
        (setq pts (cons (list (+ cx (* r (cos (+ a1 (* k da)))))
                              (+ cy (* r (sin (+ a1 (* k da))))))
                        pts)
              k (1+ k))
      )
      (reverse pts)
    )
  )
)

;; 提取 LWPOLYLINE 的 2D 顶点列表（自动展开圆弧段）
(defun pv:get-lwpoly-pts (ent / ed raw cur-pt cur-b pair vpts n i p1 p2 b seg-pts)
  (setq ed (entget ent) raw nil cur-pt nil cur-b 0.0)
  (foreach pair ed
    (cond
      ((= (car pair) 10)
       (if cur-pt
         (setq raw (cons (list cur-pt cur-b) raw))
       )
       (setq cur-pt (list (cadr pair) (caddr pair))
             cur-b  0.0)
      )
      ((= (car pair) 42)
       (setq cur-b (cdr pair))
      )
    )
  )
  (if cur-pt
    (setq raw (cons (list cur-pt cur-b) raw))
  )
  (setq raw (reverse raw)
        n   (length raw)
        vpts nil
        i   0)
  (while (< i n)
    (setq p1 (car (nth i raw))
          b  (cadr (nth i raw))
          p2 (car (nth (rem (1+ i) n) raw)))
    (if (> (abs b) 1e-6)
      (setq seg-pts (pv:sample-arc p1 p2 b 8))
      (setq seg-pts (list p1))
    )
    (foreach sp seg-pts
      (setq vpts (cons sp vpts))
    )
    (setq i (1+ i))
  )
  (reverse vpts)
)

;; 将圆 (CIRCLE) 离散采样为正多边形顶点（支持圆形风机/水箱/烟道作为障碍物）
(defun pv:get-circle-pts (ent steps / ed ctr rad cx cy da k ang pts)
  (setq ed  (entget ent)
        ctr (cdr (assoc 10 ed))
        rad (cdr (assoc 40 ed))
        cx  (car ctr)
        cy  (cadr ctr)
        da  (/ (* 2.0 pi) steps)
        k   0
        pts nil)
  (while (< k steps)
    (setq ang (* k da)
          pts (cons (list (+ cx (* rad (cos ang)))
                          (+ cy (* rad (sin ang))))
                    pts)
          k   (1+ k))
  )
  (reverse pts)
)

;; 统一提取障碍物（不可布置区域）顶点，兼容 LWPOLYLINE 与 CIRCLE
(defun pv:get-obstacle-pts (ent / etype)
  (setq etype (cdr (assoc 0 (entget ent))))
  (cond
    ((= etype "LWPOLYLINE") (pv:get-lwpoly-pts ent))
    ((= etype "CIRCLE")     (pv:get-circle-pts ent 24))
    (T nil)
  )
)

;; 计算点集在当前坐标系下的包围盒 (minx maxx miny maxy)
(defun pv:pts-bbox (pts / minx maxx miny maxy x y)
  (setq minx (car (car pts)) maxx minx
        miny (cadr (car pts)) maxy miny)
  (foreach p (cdr pts)
    (setq x (car p) y (cadr p))
    (if (< x minx) (setq minx x))
    (if (> x maxx) (setq maxx x))
    (if (< y miny) (setq miny y))
    (if (> y maxy) (setq maxy y))
  )
  (list minx maxx miny maxy)
)

;; 射线法判断点是否在封闭多边形内部
(defun pv:pt-in-poly-p (pt poly / px py inside n i j x1 y1 x2 y2)
  (setq px (car pt) py (cadr pt)
        inside nil
        n (length poly)
        i 0
        j (1- n))
  (while (< i n)
    (setq x1 (car (nth i poly)) y1 (cadr (nth i poly))
          x2 (car (nth j poly)) y2 (cadr (nth j poly)))
    (if (and (/= (> y1 py) (> y2 py))
             (< px (+ x1 (/ (* (- py y1) (- x2 x1)) (- y2 y1)))))
      (setq inside (not inside))
    )
    (setq j i i (1+ i))
  )
  inside
)

;; 叉积 (b - a) x (c - a)
(defun pv:cross (a b c)
  (- (* (- (car b) (car a)) (- (cadr c) (cadr a)))
     (* (- (cadr b) (cadr a)) (- (car c) (car a))))
)

;; 判断两线段 ab 与 cd 是否相交（含端点接触时按 strict-p 控制）
(defun pv:seg-intersect-p (a b c d strict-p / d1 d2 d3 d4 eps)
  ;; 快速排斥
  (if (or (< (max (car a) (car b)) (min (car c) (car d)))
          (> (min (car a) (car b)) (max (car c) (car d)))
          (< (max (cadr a) (cadr b)) (min (cadr c) (cadr d)))
          (> (min (cadr a) (cadr b)) (max (cadr c) (cadr d))))
    nil
    (progn
      (setq eps 1e-4
            d1 (pv:cross c d a)
            d2 (pv:cross c d b)
            d3 (pv:cross a b c)
            d4 (pv:cross a b d))
      (if strict-p
        ;; 严格相交（允许组件边刚好贴合屋面边界）
        (and (or (and (> d1 eps) (< d2 (- eps))) (and (< d1 (- eps)) (> d2 eps)))
             (or (and (> d3 eps) (< d4 (- eps))) (and (< d3 (- eps)) (> d4 eps))))
        ;; 含接触相交（组件碰到障碍物即避让）
        (and (<= (* d1 d2) eps)
             (<= (* d3 d4) eps))
      )
    )
  )
)

;; 判断轴对齐矩形 [u0, u1] x [v0, v1] 的四条边是否与多边形 poly 的任意边相交
(defun pv:rect-edges-hit-poly-p (u0 u1 v0 v1 poly strict-p / rpts n i j hit e1 e2 a b)
  (setq rpts (list (list u0 v0) (list u1 v0) (list u1 v1) (list u0 v1))
        n    (length poly)
        hit  nil
        i    0)
  (while (and (not hit) (< i 4))
    (setq e1 (nth i rpts)
          e2 (nth (rem (1+ i) 4) rpts)
          j  0)
    (while (and (not hit) (< j n))
      (setq a (nth j poly)
            b (nth (rem (1+ j) n) poly))
      (if (pv:seg-intersect-p e1 e2 a b strict-p)
        (setq hit T)
      )
      (setq j (1+ j))
    )
    (setq i (1+ i))
  )
  hit
)

;; 计算点 (px, py) 到线段 (ax, ay)-(bx, by) 的平方距离
(defun pv:pt-seg-dist-sq (px py ax ay bx by / dx dy len2 tval qx qy ex ey)
  (setq dx (- bx ax)
        dy (- by ay)
        len2 (+ (* dx dx) (* dy dy)))
  (if (< len2 1e-9)
    (progn
      (setq ex (- px ax) ey (- py ay))
      (+ (* ex ex) (* ey ey))
    )
    (progn
      (setq tval (/ (+ (* (- px ax) dx) (* (- py ay) dy)) len2))
      (if (< tval 0.0) (setq tval 0.0))
      (if (> tval 1.0) (setq tval 1.0))
      (setq qx (+ ax (* tval dx))
            qy (+ ay (* tval dy))
            ex (- px qx)
            ey (- py qy))
      (+ (* ex ex) (* ey ey))
    )
  )
)

;; 计算点 (px, py) 到轴对齐矩形 [u0, u1] x [v0, v1] 的平方距离
(defun pv:pt-rect-dist-sq (px py u0 u1 v0 v1 / dx dy)
  (setq dx (cond ((< px u0) (- u0 px)) ((> px u1) (- px u1)) (T 0.0))
        dy (cond ((< py v0) (- v0 py)) ((> py v1) (- py v1)) (T 0.0)))
  (+ (* dx dx) (* dy dy))
)

;; 计算线段 a-b 到轴对齐矩形 [u0, u1] x [v0, v1] 的精确最小平方距离
(defun pv:seg-to-rect-dist-sq (a b u0 u1 v0 v1 / ax ay bx by dmin d)
  (setq ax (car a) ay (cadr a)
        bx (car b) by (cadr b))
  (if (or (and (>= ax u0) (<= ax u1) (>= ay v0) (<= ay v1))
          (and (>= bx u0) (<= bx u1) (>= by v0) (<= by v1))
          (pv:seg-intersect-p a b (list u0 v0) (list u1 v0) nil)
          (pv:seg-intersect-p a b (list u1 v0) (list u1 v1) nil)
          (pv:seg-intersect-p a b (list u1 v1) (list u0 v1) nil)
          (pv:seg-intersect-p a b (list u0 v1) (list u0 v0) nil))
    0.0
    (progn
      (setq dmin (pv:pt-rect-dist-sq ax ay u0 u1 v0 v1))
      (setq d (pv:pt-rect-dist-sq bx by u0 u1 v0 v1))
      (if (< d dmin) (setq dmin d))
      (setq d (pv:pt-seg-dist-sq u0 v0 ax ay bx by))
      (if (< d dmin) (setq dmin d))
      (setq d (pv:pt-seg-dist-sq u1 v0 ax ay bx by))
      (if (< d dmin) (setq dmin d))
      (setq d (pv:pt-seg-dist-sq u1 v1 ax ay bx by))
      (if (< d dmin) (setq dmin d))
      (setq d (pv:pt-seg-dist-sq u0 v1 ax ay bx by))
      (if (< d dmin) (setq dmin d))
      dmin
    )
  )
)

;; 检查轴对齐矩形 [u0, u1] x [v0, v1] 到多边形 poly 任意边的距离是否小于退距 min-clr
(defun pv:rect-too-close-poly-p (u0 u1 v0 v1 poly min-clr / eff-clr lim2 n i too-close a b)
  (setq eff-clr (- min-clr 0.01))
  (if (<= eff-clr 0.0)
    nil
    (progn
      (setq lim2      (* eff-clr eff-clr)
            n         (length poly)
            i         0
            too-close nil)
      (while (and (not too-close) (< i n))
        (setq a (nth i poly)
              b (nth (rem (1+ i) n) poly))
        ;; 线段扩展 AABB 快速过滤
        (if (not (or (< (+ u1 eff-clr) (min (car a) (car b)))
                     (> (- u0 eff-clr) (max (car a) (car b)))
                     (< (+ v1 eff-clr) (min (cadr a) (cadr b)))
                     (> (- v0 eff-clr) (max (cadr a) (cadr b)))))
          (if (< (pv:seg-to-rect-dist-sq a b u0 u1 v0 v1) lim2)
            (setq too-close T)
          )
        )
        (setq i (1+ i))
      )
      too-close
    )
  )
)

;; 在长度 span 内按组件尺寸 mod-d、净距 gap 与可选通道 (ch-n, ch-w) 生成一维起排偏移序列
;; 返回 (list offsets used-span)
(defun pv:build-axis-offsets (span mod-d gap ch-n ch-w / cur grp offs last-end)
  (setq cur 0.0 grp 1 offs nil last-end 0.0)
  (while (<= (+ cur mod-d) (+ span 1e-4))
    (setq offs     (cons cur offs)
          last-end (+ cur mod-d))
    (if (> ch-n 0)
      (if (< grp ch-n)
        (setq cur (+ cur mod-d gap)
              grp (1+ grp))
        (setq cur (+ cur mod-d ch-w)
              grp 1)
      )
      (setq cur (+ cur mod-d gap))
    )
  )
  (list (reverse offs) last-end)
)

;; 判断轴对齐矩形 [u0, u1] x [v0, v1] 是否完全位于屋面边界内且满足边界/障碍安全退距
;; obs-list 元素格式: (list obs-poly (minu maxu minv maxv))
(defun pv:rect-valid-p (u0 u1 v0 v1 bound-poly obs-list bound-clr obs-clr
                        / uc vc corners ok obs op obb x y)
  (setq uc (/ (+ u0 u1) 2.0)
        vc (/ (+ v0 v1) 2.0)
        corners (list (list u0 v0) (list u1 v0) (list u1 v1) (list u0 v1) (list uc vc))
        ok T)
  ;; 1. 检查 4 个角点及中心均在边界多边形内
  (while (and ok corners)
    (if (not (pv:pt-in-poly-p (car corners) bound-poly))
      (setq ok nil)
    )
    (setq corners (cdr corners))
  )
  ;; 2. 检查组件边不跨越边界凹角，且满足组件至边界退距 (bound-clr)
  (if (and ok (pv:rect-edges-hit-poly-p u0 u1 v0 v1 bound-poly T))
    (setq ok nil)
  )
  (if (and ok (> bound-clr 1e-4) (pv:rect-too-close-poly-p u0 u1 v0 v1 bound-poly bound-clr))
    (setq ok nil)
  )
  ;; 3. 检查不与任何障碍物重叠且满足组件至不可布置区退距 (obs-clr)
  (while (and ok obs-list)
    (setq obs (car obs-list)
          op  (car obs)
          obb (cadr obs))
    ;; 含退距扩展 AABB 快速排斥
    (if (not (or (< (+ u1 obs-clr) (nth 0 obb)) (> (- u0 obs-clr) (nth 1 obb))
                 (< (+ v1 obs-clr) (nth 2 obb)) (> (- v0 obs-clr) (nth 3 obb))))
      (progn
        ;; 检查组件角点/中心落入障碍物内
        (if (or (pv:pt-in-poly-p (list u0 v0) op)
                (pv:pt-in-poly-p (list u1 v0) op)
                (pv:pt-in-poly-p (list u1 v1) op)
                (pv:pt-in-poly-p (list u0 v1) op)
                (pv:pt-in-poly-p (list uc vc) op))
          (setq ok nil)
        )
        ;; 检查障碍物顶点落入组件矩形内（防止极小柱子完全包在组件中间）
        (if ok
          (foreach p op
            (setq x (car p) y (cadr p))
            (if (and (>= x u0) (<= x u1) (>= y v0) (<= y v1))
              (setq ok nil)
            )
          )
        )
        ;; 检查边相交（防止细长采光带横穿组件）
        (if (and ok (pv:rect-edges-hit-poly-p u0 u1 v0 v1 op nil))
          (setq ok nil)
        )
        ;; 检查组件到障碍物边缘最小距离 >= obs-clr
        (if (and ok (> obs-clr 1e-4) (pv:rect-too-close-poly-p u0 u1 v0 v1 op obs-clr))
          (setq ok nil)
        )
      )
    )
    (setq obs-list (cdr obs-list))
  )
  ok
)


;;; ============================================================================
;;; 光伏组件标准块生成与绘图函数 (纯 entmake，速度极快)
;;; ============================================================================

;; 创建以 (0,0) 为几何中心的标准光伏组件块，返回块名
(defun pv:ensure-module-block (dx dy / bname hw hh inset)
  (setq bname (strcat "PV_MOD_" (itoa (fix (+ dx 0.5))) "x" (itoa (fix (+ dy 0.5)))))
  (if (not (tblsearch "BLOCK" bname))
    (progn
      (setq hw (/ dx 2.0)
            hh (/ dy 2.0)
            inset (min 35.0 (* 0.04 (min dx dy))))
      (entmake
        (list '(0 . "BLOCK")
              (cons 2 bname)
              '(70 . 0)
              '(10 0.0 0.0 0.0))
      )
      ;; 外框闭合多段线
      (entmake
        (list '(0 . "LWPOLYLINE")
              '(100 . "AcDbEntity")
              '(8 . "0")
              '(100 . "AcDbPolyline")
              '(90 . 4)
              '(70 . 1)
              (cons 10 (list (- hw) (- hh)))
              (cons 10 (list hw     (- hh)))
              (cons 10 (list hw     hh))
              (cons 10 (list (- hw) hh)))
      )
      ;; 内框（表示边框铝型材与电池片区）
      (entmake
        (list '(0 . "LWPOLYLINE")
              '(100 . "AcDbEntity")
              '(8 . "0")
              '(100 . "AcDbPolyline")
              '(90 . 4)
              '(70 . 1)
              (cons 10 (list (- inset hw) (- inset hh)))
              (cons 10 (list (- hw inset) (- inset hh)))
              (cons 10 (list (- hw inset) (- hh inset)))
              (cons 10 (list (- inset hw) (- hh inset))))
      )
      ;; 中央分割线（模拟半片电池中线）
      (if (>= dy dx)
        (entmake (list '(0 . "LINE") '(8 . "0")
                       (cons 10 (list (- inset hw) 0.0 0.0))
                       (cons 11 (list (- hw inset) 0.0 0.0))))
        (entmake (list '(0 . "LINE") '(8 . "0")
                       (cons 10 (list 0.0 (- inset hh) 0.0))
                       (cons 11 (list 0.0 (- hh inset) 0.0))))
      )
      (entmake '((0 . "ENDBLK")))
    )
  )
  bname
)

(defun pv:insert-module (bname pt ang)
  (entmake
    (list '(0 . "INSERT")
          '(8 . "PV_MODULE")
          (cons 2 bname)
          (cons 10 (list (car pt) (cadr pt) 0.0))
          '(41 . 1.0) '(42 . 1.0) '(43 . 1.0)
          (cons 50 ang))
  )
)

;; 计算折线点列总长度 (图纸单位 mm)
(defun pv:pts-length (pts / total)
  (setq total 0.0)
  (while (and pts (cdr pts))
    (setq total (+ total (distance (car pts) (cadr pts)))
          pts   (cdr pts))
  )
  total
)

(defun pv:draw-line (p1 p2 layer color-override / ed)
  (setq ed
    (append
      (list '(0 . "LINE")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbLine")
            (cons 10 (list (car p1) (cadr p1) 0.0))
            (cons 11 (list (car p2) (cadr p2) 0.0)))
    )
  )
  (entmake ed)
)

(defun pv:draw-pline (pts layer width color-override / hdr)
  (setq hdr
    (append
      (list '(0 . "LWPOLYLINE")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbPolyline")
            (cons 90 (length pts))
            '(70 . 0)
            (cons 43 width))
    )
  )
  (entmake
    (append hdr
            (mapcar '(lambda (p) (cons 10 (list (car p) (cadr p)))) pts))
  )
)

;; 绘制带 PVHELPER 扩展数据 (XDATA) 的组串多段线（关图重开后仍可读取汇总）
(defun pv:draw-pline-xdata (pts layer width color-override xdata-pairs / hdr elist)
  (regapp "PVHELPER")
  (setq hdr
    (append
      (list '(0 . "LWPOLYLINE")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbPolyline")
            (cons 90 (length pts))
            '(70 . 0)
            (cons 43 width))
    )
  )
  (setq elist
    (append hdr
            (mapcar '(lambda (p) (cons 10 (list (car p) (cadr p)))) pts)
            (list (list -3 (cons "PVHELPER" xdata-pairs))))
  )
  (entmake elist)
)

(defun pv:draw-text-left (pt str h layer color-override / ed)
  (setq ed
    (append
      (list '(0 . "TEXT")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbText")
            (cons 7 (pv:ensure-zh-style))
            (cons 10 (list (car pt) (cadr pt) 0.0))
            (cons 40 h)
            (cons 1 str)
            '(50 . 0.0))
    )
  )
  (entmake ed)
)

(defun pv:draw-text-left-xdata (pt str h layer color-override xdata-pairs / ed)
  (regapp "PVHELPER")
  (setq ed
    (append
      (list '(0 . "TEXT")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbText")
            (cons 7 (pv:ensure-zh-style))
            (cons 10 (list (car pt) (cadr pt) 0.0))
            (cons 40 h)
            (cons 1 str)
            '(50 . 0.0)
            (list -3 (cons "PVHELPER" xdata-pairs)))
    )
  )
  (entmake ed)
)

(defun pv:draw-text (pt str h ang layer color-override / ed)
  (setq ed
    (append
      (list '(0 . "TEXT")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbText")
            (cons 7 (pv:ensure-zh-style))
            (cons 10 (list (car pt) (cadr pt) 0.0))
            (cons 40 h)
            (cons 1 str)
            (cons 50 (pv:upright-angle ang))
            '(72 . 1)
            (cons 11 (list (car pt) (cadr pt) 0.0))
            '(100 . "AcDbText")
            '(73 . 2))
    )
  )
  (entmake ed)
)

(defun pv:draw-text-xdata (pt str h ang layer color-override xdata-pairs / ed)
  (regapp "PVHELPER")
  (setq ed
    (append
      (list '(0 . "TEXT")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbText")
            (cons 7 (pv:ensure-zh-style))
            (cons 10 (list (car pt) (cadr pt) 0.0))
            (cons 40 h)
            (cons 1 str)
            (cons 50 (pv:upright-angle ang))
            '(72 . 1)
            (cons 11 (list (car pt) (cadr pt) 0.0))
            '(100 . "AcDbText")
            '(73 . 2)
            (list -3 (cons "PVHELPER" xdata-pairs)))
    )
  )
  (entmake ed)
)

(defun pv:draw-circle-xdata (pt rad layer color-override xdata-pairs / ed)
  (regapp "PVHELPER")
  (setq ed
    (append
      (list '(0 . "CIRCLE")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbCircle")
            (cons 10 (list (car pt) (cadr pt) 0.0))
            (cons 40 rad)
            (list -3 (cons "PVHELPER" xdata-pairs)))
    )
  )
  (entmake ed)
)

;; 将文字旋转角归一化为始终正立可读角度 (-90° ~ +90°]，杜绝倾斜屋面文字倒置
(defun pv:upright-angle (ang / a two-pi)
  (setq two-pi (* 2.0 pi)
        a      (rem ang two-pi))
  (if (< a 0.0) (setq a (+ a two-pi)))
  (if (and (> a (+ (* 0.5 pi) 1e-4))
           (<= a (+ (* 1.5 pi) 1e-4)))
    (setq a (rem (+ a pi) two-pi))
  )
  a
)

;; 绘制原生带绘图区/打印背景遮罩的 MTEXT（随黑底/白纸自动隐形遮罩，移动时遮罩自动跟随，返回图元名）
;; attach: 1=左上, 4=左中, 5=正中(默认), 6=右中
(defun pv:draw-mtext-masked (pt str h ang layer color-override attach xdata-pairs / a ed)
  (if xdata-pairs (regapp "PVHELPER"))
  (setq a (pv:upright-angle ang))
  (setq ed
    (append
      (list '(0 . "MTEXT")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbMText")
            (cons 7 (pv:ensure-zh-style))
            (cons 10 (list (car pt) (cadr pt) 0.0))
            (cons 40 h)
            '(41 . 0.0)
            (cons 71 (if attach attach 5))
            '(72 . 5)
            (cons 1 str)
            (cons 50 a)
            '(90 . 3)
            '(63 . 256)
            '(45 . 1.18)
            '(441 . 0))
      (if xdata-pairs
        (list (list -3 (cons "PVHELPER" xdata-pairs)))
        nil)
    )
  )
  (entmakex ed)
)

;; 绘制带恒定线宽的醒目逆变器圆标（2 顶点 bulge=1.0 闭合多段线真圆，缩放全图亦清晰醒目，返回图元名）
(defun pv:draw-inv-circle-xdata (pt rad lw layer color-override xdata-pairs / x y ed)
  (if xdata-pairs (regapp "PVHELPER"))
  (setq x (car pt) y (cadr pt))
  (setq ed
    (append
      (list '(0 . "LWPOLYLINE")
            '(100 . "AcDbEntity")
            (cons 8 layer))
      (if color-override (list (cons 62 color-override)) nil)
      (list '(100 . "AcDbPolyline")
            '(90 . 2)
            '(70 . 1)
            (cons 43 lw)
            (cons 10 (list (- x rad) y))
            '(42 . 1.0)
            (cons 10 (list (+ x rad) y))
            '(42 . 1.0))
      (if xdata-pairs
        (list (list -3 (cons "PVHELPER" xdata-pairs)))
        nil)
    )
  )
  (entmakex ed)
)

;; 绘制正负极(+/-)标记圆圈与带背景遮罩符号，返回 (list circle-ent text-ent) 便于统一置顶
(defun pv:draw-polarity-mark (pt sym rad ang / col ce te)
  (setq col (if (= sym "+") 1 5)) ; 红=+ 蓝=-
  (setq ce
    (entmakex
      (list '(0 . "CIRCLE")
            '(100 . "AcDbEntity")
            '(8 . "PV_LABEL")
            (cons 62 col)
            '(100 . "AcDbCircle")
            (cons 10 (list (car pt) (cadr pt) 0.0))
            (cons 40 rad))
    )
  )
  (setq te (pv:draw-mtext-masked pt sym (* rad 1.32) ang "PV_LABEL" col 5 nil))
  (list ce te)
)

;; 估算组件块的尺寸（用于自动行归类容差与标注字高）
(defun pv:estimate-mod-size (blk-ent / ed bname ang sx sy tbl e eed pt x y minx maxx miny maxy w h vobj pmin pmax bb-ok)
  (setq ed (entget blk-ent)
        bname (cdr (assoc 2 ed))
        ang (if (assoc 50 ed) (cdr (assoc 50 ed)) 0.0)
        sx (abs (if (assoc 41 ed) (cdr (assoc 41 ed)) 1.0))
        sy (abs (if (assoc 42 ed) (cdr (assoc 42 ed)) 1.0))
        minx nil maxx nil miny nil maxy nil)
  ;; 正交摆放时优先用 ActiveX GetBoundingBox（O(1) 且原生支持嵌套块/动态块）
  (if (< (abs (sin (* 2.0 ang))) 1e-4)
    (progn
      (setq bb-ok
        (not
          (vl-catch-all-error-p
            (vl-catch-all-apply
              '(lambda ()
                 (setq vobj (vlax-ename->vla-object blk-ent))
                 (vla-GetBoundingBox vobj 'pmin 'pmax)
                 (setq pmin (vlax-safearray->list pmin)
                       pmax (vlax-safearray->list pmax)
                       w    (abs (- (car pmax) (car pmin)))
                       h    (abs (- (cadr pmax) (cadr pmin))))
                 (if (> (abs (sin ang)) 0.707)
                   (setq x w w h h x)
                 )
               )
              nil
            )
          )
        )
      )
      (if (and bb-ok (> w 50.0) (> h 50.0))
        (setq minx 0.0 maxx (/ w (max sx 1e-6)) miny 0.0 maxy (/ h (max sy 1e-6)))
      )
    )
  )
  (if (and (null minx) bname (setq tbl (tblsearch "BLOCK" bname)))
    (progn
      (setq e (cdr (assoc -2 tbl)))
      (while e
        (setq eed (entget e))
        (foreach pair eed
          (if (or (= (car pair) 10) (= (car pair) 11))
            (progn
              (setq pt (cdr pair))
              (if (and (listp pt) (numberp (car pt)) (numberp (cadr pt)))
                (progn
                  (setq x (car pt) y (cadr pt))
                  (if (or (null minx) (< x minx)) (setq minx x))
                  (if (or (null maxx) (> x maxx)) (setq maxx x))
                  (if (or (null miny) (< y miny)) (setq miny y))
                  (if (or (null maxy) (> y maxy)) (setq maxy y))
                )
              )
            )
          )
        )
        (setq e (entnext e))
      )
    )
  )
  (if (and minx maxx miny maxy)
    (list (* (- maxx minx) sx) (* (- maxy miny) sy))
    (list *PV-MOD-W* *PV-MOD-L*)
  )
)


;;; ============================================================================
;;; 命令 0: PVINIT — 一键初始化光伏设计标准图层
;;; ============================================================================
(defun c:PVINIT ()
  (pv:init-layers)
  (princ "\n[PVINIT] 光伏设计标准图层已创建完成:")
  (princ "\n  - PV_BOUNDARY (绿): 绘制可布置区域的封闭多段线 (PLINE)")
  (princ "\n  - PV_OBSTACLE (红): 绘制女儿墙阴影/采光带/风机/通道等避让区封闭多段线")
  (princ "\n  - PV_MODULE   (青): 自动排布的光伏组件块")
  (princ "\n  - PV_STRING_A~D   : 自动组串接线（4色交替区分相邻组串）")
  (princ "\n  - PV_LABEL         (白): 组串编号、正负极(+/-)标注及分区概览框")
  (princ "\n  - PV_INVERTER      (橙): 逆变器位置及额定功率标注")
  (princ "\n  - PV_DC_POS        (亮朱红 10) : 组串至逆变器正极(+)汇流线（与组串4色区分，PVHR 显隐）")
  (princ "\n  - PV_DC_NEG        (孔雀青蓝130): 组串至逆变器负极(-)汇流线（默认虚线，PVHR 显隐）")
  (princ "\n  - PV_INVERTER_LINE (亮紫 190)  : 单线示意汇流线（PVHR 显隐）")
  (princ "\n  - PV_TABLE         (白): 组串/逆变器汇总表与计算书表格 (PVTABLE / PVCALC 生成)\n")
  (princ)
)


;;; ============================================================================
;;; PVARRAY 参数面板：规格预设、横/竖独立通道、安全退距、对齐方式与实时例图
;;; 返回 T 表示用户点击确定（全局 *PV-* 参数已更新），返回 nil 表示取消
;;; ============================================================================
(defun pv:show-array-dialog (pre-mod-cnt
                               / dcl-id dlg-res
                               cur-l cur-w cur-wp cur-tilt cur-ori
                               cur-gx cur-chx-n cur-chx-w
                               cur-gy cur-chy-n cur-chy-w
                               cur-cbnd cur-cobs cur-align cur-clear
                               align-codes align-labels sz-codes sz-labels lb p
                               find-preset-idx find-align-idx find-sz-idx
                               refresh-arr-opts on-preset-change read-and-draw sync-ui on-ok)

  (defun find-preset-idx (vl vw vwp / i res p)
    (setq i 0 res (1- (length *PV-MOD-PRESETS*)))
    (foreach p *PV-MOD-PRESETS*
      (if (and (nth 1 p)
               (< (abs (- (nth 1 p) vl)) 0.5)
               (< (abs (- (nth 2 p) vw)) 0.5)
               (< (abs (- (nth 3 p) vwp)) 0.5))
        (setq res i)
      )
      (setq i (1+ i))
    )
    res
  )

  (defun find-align-idx (code / i res)
    (setq i 0 res 0)
    (foreach c align-codes
      (if (= c code) (setq res i))
      (setq i (1+ i))
    )
    res
  )

  (defun refresh-arr-opts ()
    (set_tile "txt_arr_opts" (if cur-clear "[√] 清除已有组件" "[ ] 保留已有组件"))
  )

  (defun sync-ui ()
    (set_tile "pop_mod_preset" (itoa (find-preset-idx cur-l cur-w cur-wp)))
    (set_tile "ed_mod_l"       (rtos cur-l    2 0))
    (set_tile "ed_mod_w"       (rtos cur-w    2 0))
    (set_tile "ed_mod_wp"      (rtos cur-wp   2 0))
    (set_tile "ed_tilt"        (rtos cur-tilt 2 1))
    (set_tile "rb_ori_v"       (if (= cur-ori "V") "1" "0"))
    (set_tile "rb_ori_h"       (if (= cur-ori "H") "1" "0"))
    (set_tile "ed_gap_x"       (rtos cur-gx    2 0))
    (set_tile "ed_ch_x_n"      (if (> cur-chx-n 0) (itoa cur-chx-n) ""))
    (set_tile "ed_ch_x_w"      (rtos cur-chx-w 2 0))
    (set_tile "ed_gap_y"       (rtos cur-gy    2 0))
    (set_tile "ed_ch_y_n"      (if (> cur-chy-n 0) (itoa cur-chy-n) ""))
    (set_tile "ed_ch_y_w"      (rtos cur-chy-w 2 0))
    (set_tile "ed_clr_bnd"     (rtos cur-cbnd  2 0))
    (set_tile "ed_clr_obs"     (rtos cur-cobs  2 0))
    (set_tile "pop_align"      (itoa (find-align-idx cur-align)))
    (set_tile "tg_clear_old"   (if cur-clear "1" "0"))
    (refresh-arr-opts)
    (mode_tile "ed_ch_x_w" (if (> cur-chx-n 0) 0 1))
    (mode_tile "ed_ch_y_w" (if (> cur-chy-n 0) 0 1))
  )

  (defun on-preset-change (idx / p)
    (setq p (nth idx *PV-MOD-PRESETS*))
    (if (and p (nth 1 p))
      (progn
        (setq cur-l  (nth 1 p)
              cur-w  (nth 2 p)
              cur-wp (nth 3 p))
        (set_tile "ed_mod_l"  (rtos cur-l  2 0))
        (set_tile "ed_mod_w"  (rtos cur-w  2 0))
        (set_tile "ed_mod_wp" (rtos cur-wp 2 0))
        (read-and-draw)
        (set_tile "arr_status" (strcat "已切换组件规格预设: " (nth 0 p)))
      )
    )
  )

  (defun read-and-draw (/ vl vw vwp vt vgx vcxn vcxw vgy vcyn vcyw vcb vco
                          dx dy trad sx sy albl)
    (setq vl   (pv:parse-real (get_tile "ed_mod_l"))
          vw   (pv:parse-real (get_tile "ed_mod_w"))
          vwp  (pv:parse-real (get_tile "ed_mod_wp"))
          vt   (pv:parse-real (get_tile "ed_tilt"))
          vgx  (pv:parse-real (get_tile "ed_gap_x"))
          vcxn (pv:parse-optional-ch-n (get_tile "ed_ch_x_n"))
          vcxw (pv:parse-real (get_tile "ed_ch_x_w"))
          vgy  (pv:parse-real (get_tile "ed_gap_y"))
          vcyn (pv:parse-optional-ch-n (get_tile "ed_ch_y_n"))
          vcyw (pv:parse-real (get_tile "ed_ch_y_w"))
          vcb  (pv:parse-real (get_tile "ed_clr_bnd"))
          vco  (pv:parse-real (get_tile "ed_clr_obs")))
    (if (and vl (> vl 0.0)) (setq cur-l vl))
    (if (and vw (> vw 0.0)) (setq cur-w vw))
    (if (and vwp (> vwp 0.0)) (setq cur-wp vwp))
    (if (and vt (>= vt 0.0) (< vt 85.0)) (setq cur-tilt vt))
    (if (and vgx (>= vgx 0.0)) (setq cur-gx vgx))
    (if (not (null vcxn)) (setq cur-chx-n vcxn))
    (if (and vcxw (>= vcxw 0.0)) (setq cur-chx-w vcxw))
    (if (and vgy (>= vgy 0.0)) (setq cur-gy vgy))
    (if (not (null vcyn)) (setq cur-chy-n vcyn))
    (if (and vcyw (>= vcyw 0.0)) (setq cur-chy-w vcyw))
    (if (and vcb (>= vcb 0.0)) (setq cur-cbnd vcb))
    (if (and vco (>= vco 0.0)) (setq cur-cobs vco))

    (set_tile "pop_mod_preset" (itoa (find-preset-idx cur-l cur-w cur-wp)))
    (mode_tile "ed_ch_x_w" (if (> cur-chx-n 0) 0 1))
    (mode_tile "ed_ch_y_w" (if (> cur-chy-n 0) 0 1))

    (setq trad (* cur-tilt (/ pi 180.0)))
    (if (= cur-ori "V")
      (setq dx cur-w dy (* cur-l (cos trad)))
      (setq dx cur-l dy (* cur-w (cos trad)))
    )
    (set_tile "txt_prev_1"
      (strcat "单块投影: " (rtos dx 2 0) " x " (rtos dy 2 0) " mm ("
              (if (= cur-ori "V") "竖排" "横排") ", 倾角 " (rtos cur-tilt 2 1) "度)")
    )
    (setq sx (if (> cur-chx-n 0)
               (strcat "横:每" (itoa cur-chx-n) "列留" (rtos cur-chx-w 2 0))
               (strcat "横:无通道(净" (rtos cur-gx 2 0) ")"))
          sy (if (> cur-chy-n 0)
               (strcat "竖:每" (itoa cur-chy-n) "排留" (rtos cur-chy-w 2 0))
               (strcat "竖:无通道(净" (rtos cur-gy 2 0) ")"))
          albl (cond ((= cur-align "CC") "居中对称")
                     ((= cur-align "BL") "左下对齐")
                     (T "左上对齐")))
    (set_tile "txt_prev_2" (strcat sx " | " sy))
    (set_tile "txt_prev_3"
      (strcat "退距: 边界 " (rtos cur-cbnd 2 0) "mm | 障碍 " (rtos cur-cobs 2 0) "mm | " albl)
    )
    (pv:draw-array-preview
      "img_preview" cur-l cur-w cur-ori cur-tilt
      cur-gx cur-chx-n cur-chx-w cur-gy cur-chy-n cur-chy-w cur-cbnd
    )
  )

  (defun on-ok (/ vl vw vwp vt vgx vcxn vcxw vgy vcyn vcyw vcb vco)
    (setq vl   (pv:parse-real (get_tile "ed_mod_l"))
          vw   (pv:parse-real (get_tile "ed_mod_w"))
          vwp  (pv:parse-real (get_tile "ed_mod_wp"))
          vt   (pv:parse-real (get_tile "ed_tilt"))
          vgx  (pv:parse-real (get_tile "ed_gap_x"))
          vcxn (pv:parse-optional-ch-n (get_tile "ed_ch_x_n"))
          vcxw (pv:parse-real (get_tile "ed_ch_x_w"))
          vgy  (pv:parse-real (get_tile "ed_gap_y"))
          vcyn (pv:parse-optional-ch-n (get_tile "ed_ch_y_n"))
          vcyw (pv:parse-real (get_tile "ed_ch_y_w"))
          vcb  (pv:parse-real (get_tile "ed_clr_bnd"))
          vco  (pv:parse-real (get_tile "ed_clr_obs")))
    (cond
      ((or (null vl) (<= vl 0.0))
       (set_tile "arr_status" "【提示】组件长边 L 必须为大于 0 的数字。")
       (mode_tile "ed_mod_l" 2))
      ((or (null vw) (<= vw 0.0))
       (set_tile "arr_status" "【提示】组件短边 W 必须为大于 0 的数字。")
       (mode_tile "ed_mod_w" 2))
      ((or (null vwp) (<= vwp 0.0))
       (set_tile "arr_status" "【提示】单块功率 Wp 必须为大于 0 的数字。")
       (mode_tile "ed_mod_wp" 2))
      ((or (null vt) (< vt 0.0) (>= vt 85.0))
       (set_tile "arr_status" "【提示】安装倾角必须在 0 ~ 84.9 度之间。")
       (mode_tile "ed_tilt" 2))
      ((or (null vgx) (< vgx 0.0))
       (set_tile "arr_status" "【提示】左右组件净距不能为负数。")
       (mode_tile "ed_gap_x" 2))
      ((null vcxn)
       (set_tile "arr_status" "【提示】横向每几列设通道必须为非负整数（留空或 0 表示不设通道）。")
       (mode_tile "ed_ch_x_n" 2))
      ((and (> vcxn 0) (or (null vcxw) (< vcxw 0.0)))
       (set_tile "arr_status" "【提示】横向通道宽必须为大于等于 0 的数字。")
       (mode_tile "ed_ch_x_w" 2))
      ((or (null vgy) (< vgy 0.0))
       (set_tile "arr_status" "【提示】上下组件净距不能为负数。")
       (mode_tile "ed_gap_y" 2))
      ((null vcyn)
       (set_tile "arr_status" "【提示】竖向每几排设通道必须为非负整数（留空或 0 表示不设通道）。")
       (mode_tile "ed_ch_y_n" 2))
      ((and (> vcyn 0) (or (null vcyw) (< vcyw 0.0)))
       (set_tile "arr_status" "【提示】竖向通道宽必须为大于等于 0 的数字。")
       (mode_tile "ed_ch_y_w" 2))
      ((or (null vcb) (< vcb 0.0))
       (set_tile "arr_status" "【提示】至边界距离不能为负数。")
       (mode_tile "ed_clr_bnd" 2))
      ((or (null vco) (< vco 0.0))
       (set_tile "arr_status" "【提示】至障碍距离不能为负数。")
       (mode_tile "ed_clr_obs" 2))
      (T
       (setq *PV-MOD-L*        vl
             *PV-MOD-W*        vw
             *PV-MOD-WP*       vwp
             *PV-TILT*         vt
             *PV-ORIENT*       cur-ori
             *PV-GAP-X*        vgx
             *PV-CH-X-N*       vcxn
             *PV-GAP-Y*        vgy
             *PV-CH-Y-N*       vcyn
             *PV-BOUND-CLR*    vcb
             *PV-OBS-CLR*      vco
             *PV-ALIGN*        cur-align
             *PV-CLEAR-IN-BND* cur-clear)
       (if (and vcxw (>= vcxw 0.0)) (setq *PV-CH-X-W* vcxw))
       (if (and vcyw (>= vcyw 0.0)) (setq *PV-CH-Y-W* vcyw))
       (done_dialog 1)
      )
    )
  )

  ;; 初始化局部状态
  (setq cur-l        *PV-MOD-L*
        cur-w        *PV-MOD-W*
        cur-wp       *PV-MOD-WP*
        cur-tilt     *PV-TILT*
        cur-ori      *PV-ORIENT*
        cur-gx       *PV-GAP-X*
        cur-chx-n    *PV-CH-X-N*
        cur-chx-w    *PV-CH-X-W*
        cur-gy       *PV-GAP-Y*
        cur-chy-n    *PV-CH-Y-N*
        cur-chy-w    *PV-CH-Y-W*
        cur-cbnd     *PV-BOUND-CLR*
        cur-cobs     *PV-OBS-CLR*
        cur-align    *PV-ALIGN*
        cur-clear    *PV-CLEAR-IN-BND*
        align-codes  '("CC" "TL" "BL")
        align-labels '("居中对称 (推荐)" "左上对齐 (北→南)" "左下对齐 (南→北)")
        sz-codes     '("S" "M" "L")
        sz-labels    '("紧凑 (小屏笔记本)" "标准 (默认)" "宽屏 (大显示器)")
        dlg-res      2
        dcl-id       (pv:load-dcl))

  (defun find-sz-idx (code)
    (cond ((= code "S") 0) ((= code "L") 2) (T 1))
  )

  (if (< dcl-id 0)
    (progn
      (princ "\n[错误] 无法加载 PVDesignHelper.dcl 面板文件。")
      nil
    )
    (progn
      (while (= dlg-res 2)
        (if (new_dialog (pv:dlg-name-for-size "pv_array_dlg" *PV-DLG-SIZE*) dcl-id)
          (progn
            (start_list "pop_dlg_size" 3)
            (foreach lb sz-labels (add_list lb))
            (end_list)
            (set_tile "pop_dlg_size" (itoa (find-sz-idx *PV-DLG-SIZE*)))

            (start_list "pop_mod_preset" 3)
            (foreach p *PV-MOD-PRESETS* (add_list (nth 0 p)))
            (end_list)

            (start_list "pop_align" 3)
            (foreach lb align-labels (add_list lb))
            (end_list)

            (sync-ui)
            (read-and-draw)
            (if (and pre-mod-cnt (> pre-mod-cnt 0))
              (set_tile "arr_status"
                (strcat "预检: 本边界内已有组件 " (itoa pre-mod-cnt) " 块，当前开关: "
                        (if cur-clear "[√]重排前自动清除。" "[ ]保留已有组件。")))
            )

            (action_tile "pop_dlg_size"   "(read-and-draw) (setq *PV-DLG-SIZE* (nth (atoi $value) sz-codes)) (done_dialog 2)")
            (action_tile "btn_sz_down"    "(read-and-draw) (setq *PV-DLG-SIZE* (pv:size-step *PV-DLG-SIZE* -1)) (done_dialog 2)")
            (action_tile "btn_sz_up"      "(read-and-draw) (setq *PV-DLG-SIZE* (pv:size-step *PV-DLG-SIZE* 1)) (done_dialog 2)")
            (action_tile "pop_mod_preset" "(on-preset-change (atoi $value))")
            (action_tile "rb_ori_v"       "(setq cur-ori \"V\") (read-and-draw)")
            (action_tile "rb_ori_h"       "(setq cur-ori \"H\") (read-and-draw)")
            (action_tile "ed_mod_l"       "(read-and-draw)")
            (action_tile "ed_mod_w"       "(read-and-draw)")
            (action_tile "ed_mod_wp"      "(read-and-draw)")
            (action_tile "ed_tilt"        "(read-and-draw)")
            (action_tile "ed_gap_x"       "(read-and-draw)")
            (action_tile "ed_ch_x_n"      "(read-and-draw)")
            (action_tile "ed_ch_x_w"      "(read-and-draw)")
            (action_tile "ed_gap_y"       "(read-and-draw)")
            (action_tile "ed_ch_y_n"      "(read-and-draw)")
            (action_tile "ed_ch_y_w"      "(read-and-draw)")
            (action_tile "ed_clr_bnd"     "(read-and-draw)")
            (action_tile "ed_clr_obs"     "(read-and-draw)")
            (action_tile "pop_align"      "(setq cur-align (nth (atoi $value) align-codes)) (read-and-draw)")
            (action_tile "tg_clear_old"   "(setq cur-clear (= $value \"1\")) (refresh-arr-opts)")
            (action_tile "btn_refresh"    "(read-and-draw) (set_tile \"arr_status\" \"例图已按当前参数刷新。\")")
            (action_tile "btn_ok"         "(on-ok)")
            (action_tile "btn_cancel"     "(done_dialog 0)")

            (setq dlg-res (start_dialog))
          )
          (progn
            (princ "\n[错误] 初始化排布参数面板 pv_array_dlg 失败。")
            (setq dlg-res 0)
          )
        )
      )
      (unload_dialog dcl-id)
      (= dlg-res 1)
    )
  )
)


;;; ============================================================================
;;; 命令 1: PVARRAY — 光伏组件智能排布（预设/横竖通道/安全退距/对齐/重排清理）
;;; ============================================================================
(defun c:PVARRAY (/ *error* old-cmdecho undo-started
                    sel bound-ent bound-wpts obs-ss i n oe owpts olpts obs-list
                    p1 p2 ang tilt-rad mod-dx mod-dy
                    bound-lpts bb minu maxu minv maxv
                    u-lo u-hi v-lo v-hi span-u span-v
                    v-res v-offs used-v pad-v v-list
                    u-res u-offs used-u pad-u u-list
                    cur-v cur-u col-in-grp col-placed
                    has-ch-x has-ch-y placed cleared-cnt pre-mod-cnt
                    old-ss mi mn me mpt mlp bname ctr-w kw)

  (defun *error* (msg)
    (while (> (getvar "CMDACTIVE") 0) (command))
    (if undo-started (pv:end-undo))
    (if old-cmdecho (setvar "CMDECHO" old-cmdecho))
    (if (and msg (not (member msg '("Function cancelled" "quit / exit abort"))))
      (princ (strcat "\n[错误] " msg))
      (princ "\n排布已取消。")
    )
    (princ)
  )

  (setq old-cmdecho (getvar "CMDECHO") undo-started nil)
  (pv:init-layers)
  (princ "\n=== 光伏组件智能自动排布 (PVARRAY) ===")

  ;; 1. 选择可布置区域封闭边界
  (setq sel (entsel "\n请点选屋面/地块可布置区域边界 (封闭多段线 LWPOLYLINE): "))
  (cond
    ((null sel) (princ "\n未选择边界，命令结束。"))
    ((/= "LWPOLYLINE" (cdr (assoc 0 (entget (car sel)))))
     (princ "\n[提示] 边界必须是封闭多段线 (LWPOLYLINE)。请先用 PLINE/BO 创建封闭边界。"))
    (T
     (setq bound-ent  (car sel)
           bound-wpts (pv:get-lwpoly-pts bound-ent))
     (if (< (length bound-wpts) 3)
       (princ "\n[提示] 边界顶点数不足 3 个，无法排布。")
       (progn
         ;; 2. 自动获取 PV_OBSTACLE 图层上的所有障碍物（支持 LWPOLYLINE 与 CIRCLE）
         (setq obs-ss (ssget "_X" '((0 . "LWPOLYLINE,CIRCLE") (8 . "PV_OBSTACLE"))))
         (if obs-ss
           (princ (strcat "\n自动检测到 PV_OBSTACLE 图层上 " (itoa (sslength obs-ss)) " 个不可布置区域(多段线/圆)。"))
           (progn
             (princ "\n(PV_OBSTACLE 图层暂无障碍物) 如需手动框选障碍物(多段线/圆)请框选，无障碍直接回车: ")
             (setq obs-ss (ssget '((0 . "LWPOLYLINE,CIRCLE"))))
           )
         )

         ;; 2B. 预检当前边界内已有组件数量
         (setq pre-mod-cnt 0
               old-ss (ssget "_X" '((0 . "INSERT") (8 . "PV_MODULE"))))
         (if old-ss
           (progn
             (setq mn (sslength old-ss) mi 0)
             (while (< mi mn)
               (setq me  (ssname old-ss mi)
                     mpt (cdr (assoc 10 (entget me))))
               (if (pv:pt-in-poly-p (list (car mpt) (cadr mpt)) bound-wpts)
                 (setq pre-mod-cnt (1+ pre-mod-cnt))
               )
               (setq mi (1+ mi))
             )
           )
         )
         (if (> pre-mod-cnt 0)
           (princ (strcat "\n[预检] 当前边界内检测到已有光伏组件 " (itoa pre-mod-cnt) " 块。"))
         )

         ;; 3. 弹出可视化排布参数与例图面板
         (if (not (pv:show-array-dialog pre-mod-cnt))
           (princ "\n已取消排布参数设置。")
           (progn
             (princ (strcat "\n[开关] " (if *PV-CLEAR-IN-BND* "[√]重排前清除本区已有组件" "[ ]保留本区已有组件")))
             ;; 4. 指定屋面排布基准方向（支持任意斜屋面）
             (setq p1 (getpoint "\n请点选屋面横向基准边起点 (直接回车按正东西向 0 度排布): "))
             (if p1
               (progn
                 (setq p2 (getpoint p1 "\n请点选横向基准边终点: "))
                 (setq ang (if p2 (angle (trans p1 1 0) (trans p2 1 0)) 0.0))
               )
               (setq ang 0.0)
             )

             ;; 计算投影尺寸
             (setq tilt-rad (* *PV-TILT* (/ pi 180.0)))
             (if (= *PV-ORIENT* "V")
               (setq mod-dx *PV-MOD-W*
                     mod-dy (* *PV-MOD-L* (cos tilt-rad)))
               (setq mod-dx *PV-MOD-L*
                     mod-dy (* *PV-MOD-W* (cos tilt-rad)))
             )

             ;; 将边界和所有障碍物（含圆形离散多边形）转到屋面局部坐标系
             (setq bound-lpts (mapcar '(lambda (p) (pv:w2l p ang)) bound-wpts)
                   bb   (pv:pts-bbox bound-lpts)
                   minu (nth 0 bb) maxu (nth 1 bb)
                   minv (nth 2 bb) maxv (nth 3 bb)
                   obs-list nil)

             (if obs-ss
               (progn
                 (setq n (sslength obs-ss) i 0)
                 (while (< i n)
                   (setq oe (ssname obs-ss i))
                   (if (not (equal oe bound-ent))
                     (progn
                       (setq owpts (pv:get-obstacle-pts oe))
                       (if (and owpts (>= (length owpts) 3))
                         (progn
                           (setq olpts (mapcar '(lambda (p) (pv:w2l p ang)) owpts))
                           (setq obs-list (cons (list olpts (pv:pts-bbox olpts)) obs-list))
                         )
                       )
                     )
                   )
                   (setq i (1+ i))
                 )
               )
             )

             ;; 5. 开始事务：可选清理本边界内已有旧组件 + 排布新组件
             (setvar "CMDECHO" 0)
             (pv:begin-undo)
             (setq undo-started T
                   cleared-cnt  0)

             (if *PV-CLEAR-IN-BND*
               (progn
                 (setq old-ss (ssget "_X" '((0 . "INSERT") (8 . "PV_MODULE"))))
                 (if old-ss
                   (progn
                     (setq mn (sslength old-ss) mi 0)
                     (while (< mi mn)
                       (setq me  (ssname old-ss mi)
                             mpt (cdr (assoc 10 (entget me)))
                             mlp (pv:w2l mpt ang))
                       (if (pv:pt-in-poly-p mlp bound-lpts)
                         (progn
                           (entdel me)
                           (setq cleared-cnt (1+ cleared-cnt))
                         )
                       )
                       (setq mi (1+ mi))
                     )
                   )
                 )
               )
             )

             (setq bname    (pv:ensure-module-block mod-dx mod-dy)
                   placed   0
                   has-ch-x (> *PV-CH-X-N* 0)
                   has-ch-y (> *PV-CH-Y-N* 0)
                   u-lo     (+ minu *PV-BOUND-CLR*)
                   u-hi     (- maxu *PV-BOUND-CLR*)
                   v-lo     (+ minv *PV-BOUND-CLR*)
                   v-hi     (- maxv *PV-BOUND-CLR*)
                   span-u   (- u-hi u-lo)
                   span-v   (- v-hi v-lo))

             (if (and (>= span-u mod-dx) (>= span-v mod-dy))
               (progn
                 ;; 按对齐方式生成竖向行坐标表 (v-list)
                 (setq v-res  (pv:build-axis-offsets span-v mod-dy *PV-GAP-Y* *PV-CH-Y-N* *PV-CH-Y-W*)
                       v-offs (car v-res)
                       used-v (cadr v-res))
                 (cond
                   ((= *PV-ALIGN* "BL")
                    (setq v-list (reverse (mapcar '(lambda (o) (+ v-lo o)) v-offs)))
                   )
                   ((= *PV-ALIGN* "CC")
                    (setq pad-v  (max 0.0 (/ (- span-v used-v) 2.0))
                          v-list (mapcar '(lambda (o) (- (- v-hi pad-v) o mod-dy)) v-offs))
                   )
                   (T ; TL 左上对齐
                    (setq v-list (mapcar '(lambda (o) (- v-hi o mod-dy)) v-offs))
                   )
                 )

                 (cond
                   ;; 居中对称模式：横向与竖向均按统一对称网格居中排布
                   ((= *PV-ALIGN* "CC")
                    (setq u-res  (pv:build-axis-offsets span-u mod-dx *PV-GAP-X* *PV-CH-X-N* *PV-CH-X-W*)
                          u-offs (car u-res)
                          used-u (cadr u-res)
                          pad-u  (max 0.0 (/ (- span-u used-u) 2.0))
                          u-list (mapcar '(lambda (o) (+ u-lo pad-u o)) u-offs))
                    (foreach cur-v v-list
                      (foreach cur-u u-list
                        (if (pv:rect-valid-p cur-u (+ cur-u mod-dx) cur-v (+ cur-v mod-dy)
                                             bound-lpts obs-list *PV-BOUND-CLR* *PV-OBS-CLR*)
                          (progn
                            (setq ctr-w (pv:l2w (list (+ cur-u (/ mod-dx 2.0)) (+ cur-v (/ mod-dy 2.0))) ang))
                            (pv:insert-module bname ctr-w ang)
                            (setq placed (1+ placed))
                          )
                        )
                      )
                    )
                   )
                   ;; 非居中模式 + 横向设置了通道：按列分组推进，保证纵向通道贯通对齐
                   (has-ch-x
                    (setq cur-u      u-lo
                          col-in-grp 1)
                    (while (<= (+ cur-u mod-dx) (+ u-hi 1e-4))
                      (setq col-placed 0)
                      (foreach cur-v v-list
                        (if (pv:rect-valid-p cur-u (+ cur-u mod-dx) cur-v (+ cur-v mod-dy)
                                             bound-lpts obs-list *PV-BOUND-CLR* *PV-OBS-CLR*)
                          (progn
                            (setq ctr-w (pv:l2w (list (+ cur-u (/ mod-dx 2.0)) (+ cur-v (/ mod-dy 2.0))) ang))
                            (pv:insert-module bname ctr-w ang)
                            (setq placed     (1+ placed)
                                  col-placed (1+ col-placed))
                          )
                        )
                      )
                      (if (> col-placed 0)
                        (if (< col-in-grp *PV-CH-X-N*)
                          (setq cur-u      (+ cur-u mod-dx *PV-GAP-X*)
                                col-in-grp (1+ col-in-grp))
                          (setq cur-u      (+ cur-u mod-dx *PV-CH-X-W*)
                                col-in-grp 1)
                        )
                        (setq cur-u (+ cur-u (max 100.0 (/ mod-dx 8.0))))
                      )
                    )
                   )
                   ;; 非居中模式 + 横向未设通道：逐排从西向东排布，遇障碍小步进贴边搜寻
                   (T
                    (foreach cur-v v-list
                      (setq cur-u u-lo)
                      (while (<= (+ cur-u mod-dx) (+ u-hi 1e-4))
                        (if (pv:rect-valid-p cur-u (+ cur-u mod-dx) cur-v (+ cur-v mod-dy)
                                             bound-lpts obs-list *PV-BOUND-CLR* *PV-OBS-CLR*)
                          (progn
                            (setq ctr-w (pv:l2w (list (+ cur-u (/ mod-dx 2.0)) (+ cur-v (/ mod-dy 2.0))) ang))
                            (pv:insert-module bname ctr-w ang)
                            (setq placed (1+ placed)
                                  cur-u  (+ cur-u mod-dx *PV-GAP-X*))
                          )
                          (setq cur-u (+ cur-u (max 100.0 (/ mod-dx 8.0))))
                        )
                      )
                    )
                   )
                 )
               )
             )

             (pv:end-undo)
             (setq undo-started nil)
             (setvar "CMDECHO" old-cmdecho)

             (setq kw (/ (* placed *PV-MOD-WP*) 1000.0))
             (princ "\n==============================================")
             (if (> cleared-cnt 0)
               (princ (strcat "\n[重排清理] 已自动清除本边界内原有组件: " (itoa cleared-cnt) " 块"))
             )
             (princ (strcat "\n[PVARRAY 完成] 共排布光伏组件: " (itoa placed) " 块"))
             (princ (strcat "\n  单块尺寸(投影): " (rtos mod-dx 2 0) " x " (rtos mod-dy 2 0)
                            " mm | 摆放: " (if (= *PV-ORIENT* "V") "竖排" "横排")
                            " | 对齐: " (cond ((= *PV-ALIGN* "CC") "居中对称")
                                              ((= *PV-ALIGN* "BL") "左下对齐")
                                              (T "左上对齐"))
                            " | 角度: " (rtos (* ang (/ 180.0 pi)) 2 1) "°"))
             (princ (strcat "\n  横向间距/通道 : 左右净距 " (rtos *PV-GAP-X* 2 0) "mm | "
                            (if has-ch-x
                              (strcat "每 " (itoa *PV-CH-X-N*) " 列设 " (rtos *PV-CH-X-W* 2 0) "mm 通道")
                              "不设横向通道")))
             (princ (strcat "\n  竖向间距/通道 : 上下净距 " (rtos *PV-GAP-Y* 2 0) "mm | "
                            (if has-ch-y
                              (strcat "每 " (itoa *PV-CH-Y-N*) " 排设 " (rtos *PV-CH-Y-W* 2 0) "mm 通道")
                              "不设竖向通道")))
             (princ (strcat "\n  安全退距设置  : 至边界 " (rtos *PV-BOUND-CLR* 2 0)
                            "mm | 至不可布置区 " (rtos *PV-OBS-CLR* 2 0) "mm"))
             (princ (strcat "\n  估算装机容量  : " (rtos kw 2 2) " kWp (按 " (rtos *PV-MOD-WP* 2 0) " Wp/块)"))
             (princ "\n  下一步可运行 PVSTRING 进行自动组串接线与逆变器配置。")
             (princ "\n==============================================\n")
           )
         )
       )
     )
    )
  )
  (princ)
)


;;; ============================================================================
;;; 内部算法：将选中组件按屋面局部坐标系归行并生成各组串的组件序列
;;; ============================================================================

;; 输入 blk-list 和屋面角度 ang，返回按行分组的列表:
;; (((ent wx wy u v) ...) ; Row 0 (最北排，排内从西到东)
;;  ((ent wx wy u v) ...) ; Row 1
;;  ...)
(defun pv:group-modules-to-rows (blk-list ang row-tol / items sorted rows cur-row anchor-v)
  (setq items
    (mapcar
      '(lambda (e / pt lp)
         (setq pt (cdr (assoc 10 (entget e)))
               lp (pv:w2l pt ang))
         (list e (car pt) (cadr pt) (car lp) (cadr lp))
       )
      blk-list
    )
  )
  ;; 按局部纵坐标 v 降序（北 -> 南）
  (setq sorted (pv:merge-sort items '(lambda (a b) (> (nth 4 a) (nth 4 b))))
        rows nil
        cur-row (list (car sorted))
        anchor-v (nth 4 (car sorted)))
  (foreach it (cdr sorted)
    (if (<= (abs (- (nth 4 it) anchor-v)) row-tol)
      (setq cur-row (cons it cur-row))
      (progn
        (setq rows (cons (pv:merge-sort cur-row '(lambda (a b) (< (nth 3 a) (nth 3 b)))) rows)
              cur-row (list it)
              anchor-v (nth 4 it))
      )
    )
  )
  (setq rows (cons (pv:merge-sort cur-row '(lambda (a b) (< (nth 3 a) (nth 3 b)))) rows))
  (reverse rows)
)

;; 将一维有序组件列表按每串 str-n 块切分，返回 (list full-strings remainder-list)
(defun pv:chunk-list (lst str-n / strings cur it)
  (setq strings nil cur nil)
  (foreach it lst
    (setq cur (cons it cur))
    (if (= (length cur) str-n)
      (setq strings (cons (reverse cur) strings)
            cur nil)
    )
  )
  (list (reverse strings) (reverse cur))
)

;; 生成双排 U 形回线组串（相邻两排上下配对，同侧进出，大幅缩短直流回线）
(defun pv:build-u-strings (rows str-n / half strings leftovers i n r-top r-bot
                                       k1 k2 s-top s-bot chunk-res)
  (setq half (/ str-n 2)
        strings nil
        leftovers nil
        n (length rows)
        i 0)
  (while (< i n)
    (if (< (1+ i) n)
      (progn
        (setq r-top (nth i rows)
              r-bot (nth (1+ i) rows))
        ;; 成对提取上排 half 块（西->东）+ 下排 (str-n - half) 块（东->西）形成 U 形闭环
        (while (and (>= (length r-top) half) (>= (length r-bot) (- str-n half)))
          (setq k1 half
                k2 (- str-n half)
                s-top nil
                s-bot nil)
          (while (> k1 0)
            (setq s-top (cons (car r-top) s-top)
                  r-top (cdr r-top)
                  k1 (1- k1))
          )
          (while (> k2 0)
            (setq s-bot (cons (car r-bot) s-bot)
                  r-bot (cdr r-bot)
                  k2 (1- k2))
          )
          ;; s-top 反转后为西->东，s-bot 保持反序即为东->西，首尾均在左侧！
          (setq strings (cons (append (reverse s-top) s-bot) strings))
        )
        ;; 本双排中未能配成整 U 形的余量归入蛇形余量池
        (foreach it r-top (setq leftovers (cons it leftovers)))
        (foreach it (reverse r-bot) (setq leftovers (cons it leftovers)))
        (setq i (+ i 2))
      )
      ;; 若总排数为奇数，最末单排归入余量池
      (progn
        (foreach it (nth i rows) (setq leftovers (cons it leftovers)))
        (setq i (1+ i))
      )
    )
  )
  (setq leftovers (reverse leftovers)
        chunk-res (pv:chunk-list leftovers str-n))
  (list (append (reverse strings) (car chunk-res)) (cadr chunk-res))
)

;; 按起串角落 (NW/NE/SW/SE) 重排 rows 的行序与行内列序
(defun pv:orient-rows-for-corner (rows corner / r-ord)
  (setq r-ord (if (or (= corner "SW") (= corner "SE")) (reverse rows) rows))
  (if (or (= corner "NE") (= corner "SE"))
    (mapcar 'reverse r-ord)
    r-ord
  )
)

;; 将单排组件按横向大间隙 (通道/障碍 > gap-thr) 拆分为连续水平段列表
(defun pv:split-row-runs (row mod-dx gap-thr / runs cur prev it)
  (if (null row)
    nil
    (progn
      (setq runs nil
            cur  (list (car row))
            prev (car row))
      (foreach it (cdr row)
        (if (> (- (nth 3 it) (nth 3 prev) mod-dx) gap-thr)
          (setq runs (cons (reverse cur) runs)
                cur  (list it))
          (setq cur  (cons it cur))
        )
        (setq prev it)
      )
      (reverse (cons (reverse cur) runs))
    )
  )
)

;; 将整个区域已归行的 rows 按横向与竖向通道自动划分为连续无通道的 2D 子方阵块 (Zones)
;; 返回子块行带列表: ((zone1 zone2 ...) (zone3 zone4 ...) ...)
;; 每个 zone 格式: (list u-mid v-mid zone-rows)
(defun pv:partition-rows-to-zones (rows mod-dx mod-dy str-mode
                                   / gap-thr n i r-prev r-cur v-prev v-cur dv
                                     has-small-v row-bands cur-band pair-bands
                                     zone-bands band r-runs col-clusters cl-idx
                                     run u0 u1 matched new-cl cl-u0 cl-u1 cl-rmap
                                     zlist z-rows r-idx r-found zr u-sum v-sum mcnt)
  (setq gap-thr 280.0
        n       (length rows))
  (if (= n 0)
    nil
    (progn
      ;; 1. 检测是否存在紧邻排（区分多排组阵 vs 单排均匀带通道）
      (setq has-small-v nil i 1)
      (while (< i n)
        (setq v-prev (nth 4 (car (nth (1- i) rows)))
              v-cur  (nth 4 (car (nth i rows)))
              dv     (- v-prev v-cur mod-dy))
        (if (<= dv gap-thr) (setq has-small-v T))
        (setq i (1+ i))
      )

      ;; 2. 按竖向通道 (dv > gap-thr) 将排分组为竖向排带 (row-bands)
      (setq row-bands nil
            cur-band  (list (car rows))
            i         1)
      (while (< i n)
        (setq v-prev (nth 4 (car (nth (1- i) rows)))
              v-cur  (nth 4 (car (nth i rows)))
              dv     (- v-prev v-cur mod-dy))
        (if (> dv gap-thr)
          (setq row-bands (cons (reverse cur-band) row-bands)
                cur-band  (list (nth i rows)))
          (setq cur-band  (cons (nth i rows) cur-band))
        )
        (setq i (1+ i))
      )
      (setq row-bands (reverse (cons (reverse cur-band) row-bands)))

      ;; 若全区都是单排通道且选了双排 U 形走线，则相邻两排成对合并以保证 U 形回线可用
      (if (and (not has-small-v) (= str-mode "U") (> (length row-bands) 1))
        (progn
          (setq pair-bands nil i 0)
          (while (< i (length row-bands))
            (if (< (1+ i) (length row-bands))
              (setq pair-bands (cons (append (nth i row-bands) (nth (1+ i) row-bands)) pair-bands)
                    i (+ i 2))
              (setq pair-bands (cons (nth i row-bands) pair-bands)
                    i (1+ i))
            )
          )
          (setq row-bands (reverse pair-bands))
        )
      )

      ;; 3. 在每个排带内部，按横向通道将各排拆段，并把上下重叠的列段聚类为 2D 连续子块
      (setq zone-bands nil)
      (foreach band row-bands
        ;; col-clusters 元素: (list u-min u-max ((row-idx . run-mods) ...))
        (setq col-clusters nil
              r-idx 0)
        (foreach r-cur band
          (setq r-runs (pv:split-row-runs r-cur mod-dx gap-thr))
          (foreach run r-runs
            (setq u0 (- (nth 3 (car run)) (* 0.5 mod-dx))
                  u1 (+ (nth 3 (last run)) (* 0.5 mod-dx))
                  matched nil
                  cl-idx  0)
            ;; 寻找 U 区间重叠（或间隙 <= gap-thr）的已有列簇
            (while (and (null matched) (< cl-idx (length col-clusters)))
              (setq cl-u0 (nth 0 (nth cl-idx col-clusters))
                    cl-u1 (nth 1 (nth cl-idx col-clusters)))
              (if (and (<= u0 (+ cl-u1 gap-thr)) (>= u1 (- cl-u0 gap-thr)))
                (setq matched cl-idx)
              )
              (setq cl-idx (1+ cl-idx))
            )
            (if matched
              (progn
                (setq cl-u0   (min u0 (nth 0 (nth matched col-clusters)))
                      cl-u1   (max u1 (nth 1 (nth matched col-clusters)))
                      cl-rmap (nth 2 (nth matched col-clusters))
                      r-found (assoc r-idx cl-rmap))
                (if r-found
                  (setq cl-rmap (subst (cons r-idx (append (cdr r-found) run)) r-found cl-rmap))
                  (setq cl-rmap (append cl-rmap (list (cons r-idx run))))
                )
                (setq col-clusters (pv:replace-nth col-clusters matched (list cl-u0 cl-u1 cl-rmap)))
              )
              (setq col-clusters (append col-clusters (list (list u0 u1 (list (cons r-idx run))))))
            )
          )
          (setq r-idx (1+ r-idx))
        )

        ;; 按列簇左边界从西向东排序，构建每个子块的有序行列表
        (setq col-clusters (pv:merge-sort col-clusters '(lambda (a b) (< (car a) (car b))))
              zlist nil)
        (foreach new-cl col-clusters
          (setq cl-rmap (pv:merge-sort (nth 2 new-cl) '(lambda (a b) (< (car a) (car b))))
                z-rows  (mapcar 'cdr cl-rmap)
                u-sum   0.0
                v-sum   0.0
                mcnt    0)
          (foreach zr z-rows
            (foreach it zr
              (setq u-sum (+ u-sum (nth 3 it))
                    v-sum (+ v-sum (nth 4 it))
                    mcnt  (1+ mcnt))
            )
          )
          (if (> mcnt 0)
            (setq zlist (cons (list (/ u-sum mcnt) (/ v-sum mcnt) z-rows) zlist))
          )
        )
        (if zlist
          (setq zone-bands (cons (reverse zlist) zone-bands))
        )
      )
      (reverse zone-bands)
    )
  )
)

;; 对单个连续子块（或普通 rows）按走线方式 S/U/Z 切分整串与余量
;; 改进: 在 S 模式下对双排紧邻子块，若单排不能被 str-n 整除则优先按紧凑双排小矩形块切分，令每串抱团且余量集中在一侧
(defun pv:chunk-rows-single-zone (z-rows str-n str-mode corner / orows chunk-res flat r-idx r it use-2row-block)
  (setq orows (pv:orient-rows-for-corner z-rows corner))
  (cond
    ((= str-mode "U")
     (setq chunk-res (pv:build-u-strings orows str-n))
    )
    ((= str-mode "Z")
     (setq flat nil)
     (foreach r orows
       (foreach it r (setq flat (cons it flat)))
     )
     (setq chunk-res (pv:chunk-list (reverse flat) str-n))
    )
    (T ; 默认 S 蛇形往复
     ;; 双排紧邻且单排无法整除 str-n 时，采用紧凑双排块切分避免蛇形折尾与跨排分散
     (setq use-2row-block
       (and (= (length orows) 2)
            (>= str-n 4)
            (>= (length (car orows)) (/ str-n 2))
            (>= (length (cadr orows)) (- str-n (/ str-n 2)))
            (or (/= (rem (length (car orows)) str-n) 0)
                (/= (rem (length (cadr orows)) str-n) 0))))
     (if use-2row-block
       (setq chunk-res (pv:build-u-strings orows str-n))
       (progn
         (setq flat nil r-idx 0)
         (foreach r orows
           (foreach it (if (= (rem r-idx 2) 0) r (reverse r))
             (setq flat (cons it flat))
           )
           (setq r-idx (1+ r-idx))
         )
         (setq chunk-res (pv:chunk-list (reverse flat) str-n))
       )
     )
    )
  )
  chunk-res
)

;; 给定上一个子块出口坐标 last-pt=(u v)，从目标子块 z-rows 四个角中挑选入口最近的一角，杜绝东头直跨西头
(defun pv:pick-nearest-zone-corner (z-rows last-pt fallback-corner / r-top r-bot cands best-c best-d item pt d)
  (if (or (null last-pt) (null z-rows))
    fallback-corner
    (progn
      (setq r-top (car z-rows)
            r-bot (last z-rows)
            cands (list (list "NW" (car r-top))
                        (list "NE" (last r-top))
                        (list "SW" (car r-bot))
                        (list "SE" (last r-bot)))
            best-c fallback-corner
            best-d 1e30)
      (foreach item cands
        (setq pt (cadr item))
        (if pt
          (progn
            (setq d (+ (abs (- (nth 3 pt) (car last-pt)))
                       (abs (- (nth 4 pt) (cadr last-pt)))))
            (if (< d best-d)
              (setq best-d d best-c (car item))
            )
          )
        )
      )
      best-c
    )
  )
)

;; 将一个紧凑组件团块按空间最近邻排成最短连续折线（从边缘端点出发，减少折回）
(defun pv:order-cluster-nearest (mods / seed best-s m s-val pool res cur best-m best-d d next-pool)
  (if (<= (length mods) 2)
    mods
    (progn
      ;; 选最西北边缘块作起点
      (setq seed (car mods) best-s (- (nth 3 seed) (nth 4 seed)))
      (foreach m (cdr mods)
        (setq s-val (- (nth 3 m) (nth 4 m)))
        (if (< s-val best-s) (setq best-s s-val seed m))
      )
      (setq pool (vl-remove seed mods)
            res  (list seed)
            cur  seed)
      (while pool
        (setq best-m (car pool) best-d 1e30)
        (foreach m pool
          (setq d (+ (abs (- (nth 3 m) (nth 3 cur))) (abs (- (nth 4 m) (nth 4 cur)))))
          (if (< d best-d) (setq best-d d best-m m))
        )
        (setq res  (cons best-m res)
              cur  best-m
              pool (vl-remove best-m pool))
      )
      (reverse res)
    )
  )
)

;; 方案 B: 零散余量 2D 紧凑抱团生长算法（严禁跨越 >4 块组件跨度远距硬拼，孤立零头留作未成串红圈提示）
;; 返回: (list formed-strings remaining-mods)
(defun pv:cluster-leftovers-compact (leftovers str-n mod-dx mod-dy keep-rem-p
                                     / max-step pool formed isolated seed best-s m s-val
                                       grp growing best-m best-d best-score d-near g d cx cy cu cv
                                       next-pool)
  (if (null leftovers)
    (list nil nil)
    (progn
      (setq max-step (* 4.2 (max mod-dx mod-dy))
            pool     leftovers
            formed   nil
            isolated nil)
      (while pool
        ;; 选当前剩余池最外缘一块作为生长种子
        (setq seed (car pool) best-s (+ (nth 3 seed) (- (nth 4 seed))))
        (foreach m (cdr pool)
          (setq s-val (+ (nth 3 m) (- (nth 4 m))))
          (if (< s-val best-s) (setq best-s s-val seed m))
        )
        (setq next-pool nil)
        (foreach m pool
          (if (not (equal m seed)) (setq next-pool (cons m next-pool)))
        )
        (setq pool    next-pool
              grp     (list seed)
              cu      (nth 3 seed)
              cv      (nth 4 seed)
              growing T)
        (while (and growing pool (< (length grp) str-n))
          (setq cx (/ cu (float (length grp)))
                cy (/ cv (float (length grp)))
                best-m nil
                best-score 1e30)
          (foreach m pool
            ;; 计算候选组件到当前团块中最近一块的真实距离，严格校验 <= max-step
            (setq d-near 1e30)
            (foreach g grp
              (setq d (+ (abs (- (nth 3 m) (nth 3 g))) (abs (- (nth 4 m) (nth 4 g)))))
              (if (< d d-near) (setq d-near d))
            )
            (if (<= d-near max-step)
              (progn
                ;; 优先选紧邻团块且靠近团块质心的组件，令形状高度抱团
                (setq s-val (+ d-near (* 0.35 (+ (abs (- (nth 3 m) cx)) (abs (- (nth 4 m) cy))))))
                (if (< s-val best-score)
                  (setq best-score s-val best-m m)
                )
              )
            )
          )
          (if best-m
            (progn
              (setq grp (cons best-m grp)
                    cu  (+ cu (nth 3 best-m))
                    cv  (+ cv (nth 4 best-m))
                    next-pool nil)
              (foreach m pool
                (if (not (equal m best-m)) (setq next-pool (cons m next-pool)))
              )
              (setq pool next-pool)
            )
            (setq growing nil)
          )
        )
        (cond
          ((= (length grp) str-n)
           (setq formed (cons (pv:order-cluster-nearest grp) formed))
          )
          ((and keep-rem-p (>= (length grp) 2))
           ;; 即便勾选了余量成串，也仅把相邻紧凑的小岛独立成串，绝不把远隔天窗的两端硬拼在一起
           (setq formed (cons (pv:order-cluster-nearest grp) formed))
          )
          (T
           ;; 方案 B: 凑不够整串的孤立组件全部留作未成串余量（红圈提示）
           (foreach m grp (setq isolated (cons m isolated)))
          )
        )
      )
      (list (reverse formed) (reverse isolated))
    )
  )
)

;; 统计全部组串中跨通道（相邻组件间距超过单块+280mm）的跳转次数
(defun pv:count-aisle-crossings (all-strs mod-dx mod-dy / cnt s prev it)
  (setq cnt 0)
  (foreach s all-strs
    (if (> (length s) 1)
      (progn
        (setq prev (car s))
        (foreach it (cdr s)
          (if (or (> (- (abs (- (nth 3 it) (nth 3 prev))) mod-dx) 280.0)
                  (> (- (abs (- (nth 4 it) (nth 4 prev))) mod-dy) 280.0))
            (setq cnt (1+ cnt))
          )
          (setq prev it)
        )
      )
    )
  )
  cnt
)

;; 基于预缓存 zone-bands 的通道隔离+紧凑抱团成串算法（避免 4 角比选重复划分区域）
;; 返回 (list all-strs rem-mods full-cnt cross-aisle-cnt)
(defun pv:compute-strings-from-zones (zone-bands mod-dx mod-dy str-n str-mode corner keep-rem-p
                                      / ordered-bands b-idx z-band z-ord z z-corner last-pt
                                        z-res zone-fulls leftovers s it clust-res
                                        full-strs rem-mods all-strs cross-cnt)
  (setq ordered-bands (if (or (= corner "SW") (= corner "SE")) (reverse zone-bands) zone-bands)
        zone-fulls    nil
        leftovers     nil
        last-pt       nil
        b-idx         0)

  (foreach z-band ordered-bands
    (setq z-ord
      (if (or (= corner "NE") (= corner "SE"))
        (if (= (rem b-idx 2) 0) (reverse z-band) z-band)
        (if (= (rem b-idx 2) 0) z-band (reverse z-band))
      )
    )
    (foreach z z-ord
      (setq z-corner (if last-pt (pv:pick-nearest-zone-corner (nth 2 z) last-pt corner) corner)
            z-res    (pv:chunk-rows-single-zone (nth 2 z) str-n str-mode z-corner))
      (foreach s (car z-res)
        (setq zone-fulls (cons s zone-fulls))
      )
      (foreach it (cadr z-res)
        (setq leftovers (cons it leftovers))
      )
      (cond
        ((cadr z-res)
         (setq it (last (cadr z-res)) last-pt (list (nth 3 it) (nth 4 it))))
        ((car z-res)
         (setq it (last (last (car z-res))) last-pt (list (nth 3 it) (nth 4 it))))
      )
    )
    (setq b-idx (1+ b-idx))
  )

  ;; 方案 B: 对各子块剩余组件做 2D 紧凑抱团生长，严禁跨远距硬拼
  (setq clust-res (pv:cluster-leftovers-compact (reverse leftovers) str-n mod-dx mod-dy keep-rem-p)
        full-strs (append (reverse zone-fulls) (car clust-res))
        rem-mods  (cadr clust-res)
        all-strs  full-strs
        cross-cnt (pv:count-aisle-crossings all-strs mod-dx mod-dy))
  (list all-strs rem-mods (length full-strs) cross-cnt)
)

;; 兼容包装入口: 通道隔离优先成串算法
(defun pv:compute-strings-from-rows (rows mod-dx mod-dy str-n str-mode corner keep-rem-p)
  (pv:compute-strings-from-zones
    (pv:partition-rows-to-zones rows mod-dx mod-dy str-mode)
    mod-dx mod-dy str-n str-mode corner keep-rem-p)
)

;; 评估单条组串走线质量 -> (list cross-cnt jumps turns ortho-len)
;;   cross-cnt: 跨通道次数; jumps: 斜向跳接/回跳次数; turns: 折回/转向次数; ortho-len: 串内正交总长(mm)
(defun pv:string-wire-metrics (smods mod-dx mod-dy
                               / cross jumps turns olen prev prev-dir it du dv adu adv dir)
  (setq cross 0 jumps 0 turns 0 olen 0.0 prev-dir nil)
  (if (> (length smods) 1)
    (progn
      (setq prev (car smods))
      (foreach it (cdr smods)
        (setq du  (- (nth 3 it) (nth 3 prev))
              dv  (- (nth 4 it) (nth 4 prev))
              adu (abs du)
              adv (abs dv)
              olen (+ olen adu adv))
        (if (or (> (- adu mod-dx) 280.0) (> (- adv mod-dy) 280.0))
          (setq cross (1+ cross))
        )
        (cond
          ((<= adv (* 0.35 mod-dy))
           (setq dir (if (>= du 0.0) "E" "W"))
           (if (> (- adu mod-dx) (* 0.6 mod-dx)) (setq jumps (1+ jumps)))
          )
          ((<= adu (* 0.35 mod-dx))
           (setq dir (if (>= dv 0.0) "N" "S"))
           (if (> (- adv mod-dy) (* 0.6 mod-dy)) (setq jumps (1+ jumps)))
          )
          (T
           (setq dir "J" jumps (1+ jumps))
          )
        )
        (if (and prev-dir (/= dir prev-dir))
          (setq turns (1+ turns))
        )
        (setq prev-dir dir prev it)
      )
    )
  )
  (list cross jumps turns olen)
)

;; 比较两个走线指标 m1 是否严格优于 m2（跨通道少 -> 跳接少 -> 折回少 -> 正交线长明显更短）
(defun pv:metric-better-p (m1 m2)
  (cond
    ((< (nth 0 m1) (nth 0 m2)) T)
    ((> (nth 0 m1) (nth 0 m2)) nil)
    ((< (nth 1 m1) (nth 1 m2)) T)
    ((> (nth 1 m1) (nth 1 m2)) nil)
    ((< (nth 2 m1) (nth 2 m2)) T)
    ((> (nth 2 m1) (nth 2 m2)) nil)
    ((< (+ (nth 3 m1) 150.0) (nth 3 m2)) T)
    (T nil)
  )
)

;; 将单串组件按指定轴分组（by-row-p = T 按行 v 降序/内按 u 升序; nil 按列 u 升序/内按 v 降序）
(defun pv:group-smods-axis (smods tol by-row-p / sorted groups cur-g anchor it val)
  (if (null smods)
    nil
    (progn
      (setq sorted
        (if by-row-p
          (pv:merge-sort smods '(lambda (a b) (> (nth 4 a) (nth 4 b))))
          (pv:merge-sort smods '(lambda (a b) (< (nth 3 a) (nth 3 b))))
        )
      )
      (setq groups nil
            cur-g  (list (car sorted))
            anchor (if by-row-p (nth 4 (car sorted)) (nth 3 (car sorted))))
      (foreach it (cdr sorted)
        (setq val (if by-row-p (nth 4 it) (nth 3 it)))
        (if (<= (abs (- val anchor)) tol)
          (setq cur-g (cons it cur-g))
          (progn
            (setq groups
              (cons (if by-row-p
                      (pv:merge-sort cur-g '(lambda (a b) (< (nth 3 a) (nth 3 b))))
                      (pv:merge-sort cur-g '(lambda (a b) (> (nth 4 a) (nth 4 b)))))
                    groups)
                  cur-g  (list it)
                  anchor val)
          )
        )
      )
      (setq groups
        (cons (if by-row-p
                (pv:merge-sort cur-g '(lambda (a b) (< (nth 3 a) (nth 3 b))))
                (pv:merge-sort cur-g '(lambda (a b) (> (nth 4 a) (nth 4 b)))))
              groups))
      (reverse groups)
    )
  )
)

;; 从有序分组列表按就近首尾衔接生成单串有序序列（避免强制奇偶反转造成的长斜回跳）
(defun pv:stitch-groups-nearest (groups rev-first-p / res g1 last-pt g p-head p-tail d1 d2 chosen)
  (if (null groups)
    nil
    (progn
      (setq g1 (if rev-first-p (reverse (car groups)) (car groups))
            res (reverse g1)
            last-pt (car res))
      (foreach g (cdr groups)
        (setq p-head (car g)
              p-tail (last g)
              d1 (+ (abs (- (nth 3 p-head) (nth 3 last-pt))) (abs (- (nth 4 p-head) (nth 4 last-pt))))
              d2 (+ (abs (- (nth 3 p-tail) (nth 3 last-pt))) (abs (- (nth 4 p-tail) (nth 4 last-pt))))
              chosen (if (<= d1 d2) g (reverse g)))
        (foreach it chosen
          (setq res (cons it res))
        )
        (setq last-pt (car res))
      )
      (reverse res)
    )
  )
)

;; 仅对出现折回/跳接的单串，自动试算 4 个局部起串角（行优先+列优先），择优减少折回；
;; 无折回的单串保持主优选起串角不动！返回 (list final-smods optimized-p)
(defun pv:optimize-single-string (smods mod-dx mod-dy
                                  / base-m s-rows s-cols best-s best-m changed
                                    c r-ord c-ord cand cm)
  (setq base-m (pv:string-wire-metrics smods mod-dx mod-dy))
  ;; 无跨通道、无跳接且至多 2 次规整折向（直线或紧凑 U 形）直接跳过 8 方向重排，大幅提速并保护紧致块形
  (if (and (= (nth 0 base-m) 0) (= (nth 1 base-m) 0) (<= (nth 2 base-m) 2))
    (list smods nil)
    (progn
      (setq s-rows  (pv:group-smods-axis smods (* 0.45 mod-dy) T)
            s-cols  (pv:group-smods-axis smods (* 0.45 mod-dx) nil)
            best-s  smods
            best-m  base-m
            changed nil)
      (foreach c '("NW" "NE" "SW" "SE")
        ;; 候选 A: 按角 c 行优先就近顺延
        (setq r-ord (if (or (= c "SW") (= c "SE")) (reverse s-rows) s-rows)
              cand  (pv:stitch-groups-nearest r-ord (or (= c "NE") (= c "SE")))
              cm    (pv:string-wire-metrics cand mod-dx mod-dy))
        (if (pv:metric-better-p cm best-m)
          (setq best-s cand best-m cm changed T)
        )
        ;; 候选 B: 按角 c 列优先就近顺延（对窄长竖条子块可大幅减少折回）
        (setq c-ord (if (or (= c "NE") (= c "SE")) (reverse s-cols) s-cols)
              cand  (pv:stitch-groups-nearest c-ord (or (= c "SW") (= c "SE")))
              cm    (pv:string-wire-metrics cand mod-dx mod-dy))
        (if (pv:metric-better-p cm best-m)
          (setq best-s cand best-m cm changed T)
        )
      )
      (list best-s changed)
    )
  )
)

;; 汇总整套组串的总走线指标 (tot-cross tot-jumps tot-turns tot-len)
(defun pv:eval-strings-total (all-strs mod-dx mod-dy / tc tj tt tl s m)
  (setq tc 0 tj 0 tt 0 tl 0.0)
  (foreach s all-strs
    (setq m  (pv:string-wire-metrics s mod-dx mod-dy)
          tc (+ tc (nth 0 m))
          tj (+ tj (nth 1 m))
          tt (+ tt (nth 2 m))
          tl (+ tl (nth 3 m)))
  )
  (list tc tj tt tl)
)

;; 主起串角优选（AUTO 自动比选 4 角，且 zone-bands 仅划分一次复用提速 4 倍）+ 仅对异常串纠偏起串角
;; 返回 (list opt-all-strs rem-mods full-cnt final-cross-cnt chosen-corner opt-str-cnt tot-turns)
(defun pv:resolve-strings-with-auto-opt (rows mod-dx mod-dy str-n str-mode corner-opt keep-rem-p
                                         / zone-bands best-corner best-res best-m c res m
                                           raw-strs rem-mods full-cnt
                                           opt-strs opt-cnt s opt-r final-m)
  (setq zone-bands (pv:partition-rows-to-zones rows mod-dx mod-dy str-mode))
  (if (= corner-opt "AUTO")
    (progn
      (setq best-corner "NW" best-res nil best-m nil)
      (foreach c '("NW" "NE" "SW" "SE")
        (setq res (pv:compute-strings-from-zones zone-bands mod-dx mod-dy str-n str-mode c keep-rem-p)
              m   (pv:eval-strings-total (nth 0 res) mod-dx mod-dy))
        (if (or (null best-m) (pv:metric-better-p m best-m))
          (setq best-corner c best-res res best-m m)
        )
      )
    )
    (setq best-corner corner-opt
          best-res    (pv:compute-strings-from-zones zone-bands mod-dx mod-dy str-n str-mode best-corner keep-rem-p))
  )

  (setq raw-strs (nth 0 best-res)
        rem-mods (nth 1 best-res)
        full-cnt (nth 2 best-res)
        opt-strs nil
        opt-cnt  0)

  ;; 逐串检查：规整串直接保留；出现跳接或过多折回则单串独立优化起串角
  (foreach s raw-strs
    (setq opt-r (pv:optimize-single-string s mod-dx mod-dy)
          opt-strs (cons (car opt-r) opt-strs))
    (if (cadr opt-r) (setq opt-cnt (1+ opt-cnt)))
  )
  (setq opt-strs (reverse opt-strs)
        final-m  (pv:eval-strings-total opt-strs mod-dx mod-dy))

  (list opt-strs rem-mods full-cnt (nth 0 final-m) best-corner opt-cnt (nth 2 final-m))
)

;; 将有序行列表按 S/U/Z 模式展开为连续组件列表，供自定义各串块数（size-list）切分
(defun pv:flatten-rows-for-mode (z-rows str-mode corner / orows flat r-idx r it r1 r2)
  (setq orows (pv:orient-rows-for-corner z-rows corner)
        flat  nil)
  (cond
    ((= str-mode "Z")
     (foreach r orows
       (foreach it r (setq flat (cons it flat)))
     )
    )
    ((= str-mode "U")
     (setq r-idx 0)
     (while (< r-idx (length orows))
       (setq r1 (nth r-idx orows))
       (if (< (1+ r-idx) (length orows))
         (progn
           (setq r2 (nth (1+ r-idx) orows))
           (foreach it r1 (setq flat (cons it flat)))
           (foreach it (reverse r2) (setq flat (cons it flat)))
           (setq r-idx (+ r-idx 2))
         )
         (progn
           (foreach it r1 (setq flat (cons it flat)))
           (setq r-idx (1+ r-idx))
         )
       )
     )
    )
    (T ; S 蛇形
     (setq r-idx 0)
     (foreach r orows
       (foreach it (if (= (rem r-idx 2) 0) r (reverse r))
         (setq flat (cons it flat))
       )
       (setq r-idx (1+ r-idx))
     )
    )
  )
  (reverse flat)
)

;; 基于预缓存 zone-bands 按自定义串长列表 size-list 紧致切分组串（子块首尾最近衔接 + 双排块状抱团）
;; 返回: (list all-strs rem-mods full-cnt cross-cnt)
(defun pv:compute-strings-by-sizes-from-zones (zone-bands mod-dx mod-dy size-list str-mode corner
                                               / ordered-bands b-idx z-band z-ord z z-corner z-rows
                                                 orows r-top r-bot last-pt flat it rem-lst strs
                                                 rem-sizes sz half k1 k2 s-top s-bot cur k cross-cnt)
  (setq ordered-bands (if (or (= corner "SW") (= corner "SE")) (reverse zone-bands) zone-bands)
        strs          nil
        rem-sizes     size-list
        flat          nil
        last-pt       nil
        b-idx         0)
  (foreach z-band ordered-bands
    (setq z-ord
      (if (or (= corner "NE") (= corner "SE"))
        (if (= (rem b-idx 2) 0) (reverse z-band) z-band)
        (if (= (rem b-idx 2) 0) z-band (reverse z-band))
      )
    )
    (foreach z z-ord
      (setq z-rows   (nth 2 z)
            z-corner (if last-pt (pv:pick-nearest-zone-corner z-rows last-pt corner) corner)
            orows    (pv:orient-rows-for-corner z-rows z-corner))
      ;; 若没有待拼尾料且当前子块为 2 排紧邻（S/U 模式），直接按紧凑双排小矩形块切出各 sz
      (if (and (null flat) (= (length orows) 2) (or (= str-mode "S") (= str-mode "U")))
        (progn
          (setq r-top (car orows) r-bot (cadr orows))
          (while (and rem-sizes
                      (>= (car rem-sizes) 4)
                      (>= (length r-top) (/ (car rem-sizes) 2))
                      (>= (length r-bot) (- (car rem-sizes) (/ (car rem-sizes) 2))))
            (setq sz    (car rem-sizes)
                  half  (/ sz 2)
                  k1    half
                  k2    (- sz half)
                  s-top nil
                  s-bot nil)
            (while (> k1 0)
              (setq s-top (cons (car r-top) s-top) r-top (cdr r-top) k1 (1- k1))
            )
            (while (> k2 0)
              (setq s-bot (cons (car r-bot) s-bot) r-bot (cdr r-bot) k2 (1- k2))
            )
            (setq strs      (cons (append (reverse s-top) s-bot) strs)
                  rem-sizes (cdr rem-sizes))
          )
          ;; 子块内剩余少量组件按双排紧邻顺序排入连续尾料，就近衔接下一个子块
          (foreach it r-top (setq flat (cons it flat)))
          (foreach it (reverse r-bot) (setq flat (cons it flat)))
          (if flat
            (setq it (car flat) last-pt (list (nth 3 it) (nth 4 it)))
            (if strs (setq it (last (car strs)) last-pt (list (nth 3 it) (nth 4 it))))
          )
        )
        (progn
          (foreach it (pv:flatten-rows-for-mode z-rows str-mode z-corner)
            (setq flat (cons it flat))
          )
          (if flat (setq it (car flat) last-pt (list (nth 3 it) (nth 4 it))))
        )
      )
      ;; 若连续尾料已够切出后续串长，立即切出以保持与当前子块紧邻
      (if (and flat rem-sizes (>= (length flat) (car rem-sizes)))
        (progn
          (setq rem-lst (reverse flat) flat nil)
          (while (and rem-sizes (> (car rem-sizes) 0) (>= (length rem-lst) (car rem-sizes)))
            (setq sz (car rem-sizes) cur nil k 0)
            (while (< k sz)
              (setq cur (cons (car rem-lst) cur) rem-lst (cdr rem-lst) k (1+ k))
            )
            (setq strs      (cons (reverse cur) strs)
                  rem-sizes (cdr rem-sizes))
          )
          (setq flat (reverse rem-lst))
          (if flat (setq it (car flat) last-pt (list (nth 3 it) (nth 4 it))))
        )
      )
    )
    (setq b-idx (1+ b-idx))
  )
  ;; 末尾剩余组件再做最后切分
  (setq rem-lst (reverse flat))
  (while (and rem-sizes (> (car rem-sizes) 0) (>= (length rem-lst) (car rem-sizes)))
    (setq sz (car rem-sizes) cur nil k 0)
    (while (< k sz)
      (setq cur (cons (car rem-lst) cur) rem-lst (cdr rem-lst) k (1+ k))
    )
    (setq strs      (cons (reverse cur) strs)
          rem-sizes (cdr rem-sizes))
  )
  (setq strs      (reverse strs)
        cross-cnt (pv:count-aisle-crossings strs mod-dx mod-dy))
  (list strs rem-lst (length strs) cross-cnt)
)

;; 兼容包装入口: 按自定义串长列表 size-list 切分组串
(defun pv:compute-strings-by-sizes (rows mod-dx mod-dy size-list str-mode corner)
  (pv:compute-strings-by-sizes-from-zones
    (pv:partition-rows-to-zones rows mod-dx mod-dy str-mode)
    mod-dx mod-dy size-list str-mode corner)
)

;; 按自定义串长列表 size-list 优选主起串角并纠偏折回单串（zone-bands 仅划分 1 次，4 倍提速）
(defun pv:resolve-strings-by-sizes (rows mod-dx mod-dy size-list str-mode corner-opt
                                    / zone-bands best-corner best-res best-m c res m
                                      raw-strs rem-mods full-cnt
                                      opt-strs opt-cnt s opt-r final-m)
  (setq zone-bands (pv:partition-rows-to-zones rows mod-dx mod-dy str-mode))
  (if (= corner-opt "AUTO")
    (progn
      (setq best-corner "NW" best-res nil best-m nil)
      (foreach c '("NW" "NE" "SW" "SE")
        (setq res (pv:compute-strings-by-sizes-from-zones zone-bands mod-dx mod-dy size-list str-mode c)
              m   (pv:eval-strings-total (nth 0 res) mod-dx mod-dy))
        (if (or (null best-m) (pv:metric-better-p m best-m))
          (setq best-corner c best-res res best-m m)
        )
      )
    )
    (setq best-corner corner-opt
          best-res    (pv:compute-strings-by-sizes-from-zones zone-bands mod-dx mod-dy size-list str-mode best-corner))
  )
  (setq raw-strs (nth 0 best-res)
        rem-mods (nth 1 best-res)
        full-cnt (nth 2 best-res)
        opt-strs nil
        opt-cnt  0)
  (foreach s raw-strs
    (setq opt-r    (pv:optimize-single-string s mod-dx mod-dy)
          opt-strs (cons (car opt-r) opt-strs))
    (if (cadr opt-r) (setq opt-cnt (1+ opt-cnt)))
  )
  (setq opt-strs (reverse opt-strs)
        final-m  (pv:eval-strings-total opt-strs mod-dx mod-dy))
  (list opt-strs rem-mods full-cnt (nth 0 final-m) best-corner opt-cnt (nth 2 final-m))
)

;; 为单条组串生成精简矩形块列表 ((u0 u1 v0 v1) ...)，用于其他串跳线防穿串碰撞检测
(defun pv:build-single-str-slabs (smods mod-dx mod-dy / s-rows)
  (if (null smods)
    nil
    (progn
      (setq s-rows (pv:group-smods-axis smods (* 0.45 mod-dy) T))
      (pv:build-mod-slabs s-rows mod-dx mod-dy)
    )
  )
)

;; 检查折线所有线段是否穿过给定组件矩形块列表（不豁免首尾段，专用于组串跳线防穿其他串）
(defun pv:path-hits-modules-p (pts slabs / hit cur nxt)
  (setq hit nil cur pts)
  (while (and (not hit) (cdr cur))
    (setq nxt (cdr cur))
    (if (pv:seg-hits-modules-p (car cur) (car nxt) slabs)
      (setq hit T)
    )
    (setq cur nxt)
  )
  hit
)

;; 组串内跳线避让其他串组件绕行：优先沿横向/竖向通道生成 3 段 U 形绕行，其次 4 段走廊绕行，严格保证全程不穿 other-slabs
(defun pv:route-jump-avoid-slabs (p1 p2 route-poly chan-us chan-vs other-slabs
                                  / u1 v1 u2 v2 best-p best-len cv cu cand clen
                                    near-us near-vs u-br1 u-br2 v-br1 v-br2)
  (setq u1 (car p1) v1 (cadr p1)
        u2 (car p2) v2 (cadr p2)
        best-p nil
        best-len 1e30)
  ;; 1) 3 段水平通道 U 形绕行: p1 -> (u1 cv) -> (u2 cv) -> p2
  (foreach cv chan-vs
    (setq cand (list p1 (list u1 cv) (list u2 cv) p2))
    (if (and (or (null route-poly) (pv:path-inside-poly-p cand route-poly))
             (not (pv:path-hits-modules-p cand other-slabs)))
      (progn
        (setq clen (+ (abs (- cv v1)) (abs (- u2 u1)) (abs (- v2 cv))))
        (if (< clen best-len) (setq best-len clen best-p cand))
      )
    )
  )
  ;; 2) 3 段竖向通道 U 形绕行: p1 -> (cu v1) -> (cu v2) -> p2
  (foreach cu chan-us
    (setq cand (list p1 (list cu v1) (list cu v2) p2))
    (if (and (or (null route-poly) (pv:path-inside-poly-p cand route-poly))
             (not (pv:path-hits-modules-p cand other-slabs)))
      (progn
        (setq clen (+ (abs (- cu u1)) (abs (- v2 v1)) (abs (- u2 cu))))
        (if (< clen best-len) (setq best-len clen best-p cand))
      )
    )
  )
  ;; 3) 若 3 段皆受挡，尝试邻近通道组合的 4 段 Z/S 形走廊绕行
  (if (and (null best-p) chan-us chan-vs)
    (progn
      (setq u-br1 (pv:bracket-channels chan-us u1)
            u-br2 (pv:bracket-channels chan-us u2)
            v-br1 (pv:bracket-channels chan-vs v1)
            v-br2 (pv:bracket-channels chan-vs v2)
            near-us (list (car u-br1) (cadr u-br1) (car u-br2) (cadr u-br2))
            near-vs (list (car v-br1) (cadr v-br1) (car v-br2) (cadr v-br2)))
      (foreach cu near-us
        (foreach cv near-vs
          (if (and cu cv)
            (progn
              ;; 路线 A: p1 -> (u1 cv) -> (cu cv) -> (cu v2) -> p2
              (setq cand (list p1 (list u1 cv) (list cu cv) (list cu v2) p2))
              (if (and (or (null route-poly) (pv:path-inside-poly-p cand route-poly))
                       (not (pv:path-hits-modules-p cand other-slabs)))
                (progn
                  (setq clen (+ (abs (- cv v1)) (abs (- cu u1)) (abs (- v2 cv)) (abs (- u2 cu))))
                  (if (< clen best-len) (setq best-len clen best-p cand))
                )
              )
              ;; 路线 B: p1 -> (cu v1) -> (cu cv) -> (u2 cv) -> p2
              (setq cand (list p1 (list cu v1) (list cu cv) (list u2 cv) p2))
              (if (and (or (null route-poly) (pv:path-inside-poly-p cand route-poly))
                       (not (pv:path-hits-modules-p cand other-slabs)))
                (progn
                  (setq clen (+ (abs (- cu u1)) (abs (- cv v1)) (abs (- u2 cu)) (abs (- v2 cv))))
                  (if (< clen best-len) (setq best-len clen best-p cand))
                )
              )
            )
          )
        )
      )
    )
  )
  best-p
)

;; 将组串内跨排/跨通道跳接转为规整正交折线，且严格避让其他组串的组件（优先选不穿其他串的 L 拐角，必要时借通道绕行）
;; 返回: (list world-pts cross-other-cnt)
(defun pv:orthogonalize-string-pts (smods ang mod-dx mod-dy route-poly other-slabs chan-us chan-vs
                                    / lpts prev it u1 v1 u2 v2 p1 p2 adu adv
                                      is-jump c1 c2 ok1 ok2 det dp cross-other)
  (if (<= (length smods) 1)
    (list (mapcar '(lambda (it) (list (nth 1 it) (nth 2 it))) smods) 0)
    (progn
      (setq prev        (car smods)
            lpts        (list (list (nth 3 prev) (nth 4 prev)))
            cross-other 0)
      (foreach it (cdr smods)
        (setq u1  (nth 3 prev) v1 (nth 4 prev)
              u2  (nth 3 it)   v2 (nth 4 it)
              p1  (list u1 v1) p2 (list u2 v2)
              adu (abs (- u2 u1))
              adv (abs (- v2 v1))
              is-jump (or (> adu (* 1.15 mod-dx))
                          (> adv (* 1.15 mod-dy))
                          (and (> adu (* 0.35 mod-dx)) (> adv (* 0.35 mod-dy)))))
        (cond
          ;; 常规紧邻组件：直连，零额外开销
          ((not is-jump)
           (setq lpts (cons p2 lpts))
          )
          ;; 同排/同列远距跳接且直线不穿其他串组件：直接拉直
          ((and (or (<= adu (* 0.35 mod-dx)) (<= adv (* 0.35 mod-dy)))
                (or (null other-slabs) (not (pv:seg-hits-modules-p p1 p2 other-slabs))))
           (setq lpts (cons p2 lpts))
          )
          ;; 跨排/错位/受遮挡跳接：先比选不穿其他串的 L 形拐点，若两侧皆穿则沿通道绕行！
          (T
           (setq c1  (list u1 v2)
                 c2  (list u2 v1)
                 ok1 (and (or (null route-poly) (pv:path-inside-poly-p (list p1 c1 p2) route-poly))
                          (or (null other-slabs)
                              (and (not (pv:seg-hits-modules-p p1 c1 other-slabs))
                                   (not (pv:seg-hits-modules-p c1 p2 other-slabs)))))
                 ok2 (and (or (null route-poly) (pv:path-inside-poly-p (list p1 c2 p2) route-poly))
                          (or (null other-slabs)
                              (and (not (pv:seg-hits-modules-p p1 c2 other-slabs))
                                   (not (pv:seg-hits-modules-p c2 p2 other-slabs))))))
           (cond
             (ok1 (setq lpts (cons p2 (cons c1 lpts))))
             (ok2 (setq lpts (cons p2 (cons c2 lpts))))
             ((and other-slabs (or chan-us chan-vs))
              ;; 两个直角拐点都会穿过其他串：借道最近通道/排缝做 3/4 段严格无穿串绕行
              (setq det (pv:route-jump-avoid-slabs p1 p2 route-poly chan-us chan-vs other-slabs))
              (if (and det (> (length det) 2))
                (foreach dp (cdr det)
                  (setq lpts (cons dp lpts))
                )
                (progn
                  (setq lpts (cons p2 (cons c1 lpts))
                        cross-other (1+ cross-other))
                )
              )
             )
             (T
              (setq lpts (cons p2 (cons c1 lpts)))
              (if (and other-slabs (pv:path-hits-modules-p (list p1 c1 p2) other-slabs))
                (setq cross-other (1+ cross-other))
              )
             )
           )
          )
        )
        (setq prev it)
      )
      (setq lpts (pv:simplify-ortho-pts (reverse lpts)))
      (list (mapcar '(lambda (lp) (pv:l2w lp ang)) lpts) cross-other)
    )
  )
)


;;; ============================================================================
;;; 区域内受限正交汇流布线引擎（绝不越出光伏区域 + 通道走廊优先 + 并行防重叠）
;;; ============================================================================

;; 自动匹配包裹当前选中组件块的 PV_BOUNDARY 边界多段线（返回局部坐标顶点列表或 nil）
(defun pv:find-enclosing-boundary (blk-list ang
                                   / ss n i ent wpts lpts best-poly best-cnt
                                     sample-pts cnt pt lp)
  (setq ss (ssget "_X" '((0 . "LWPOLYLINE") (8 . "PV_BOUNDARY"))))
  (if (not ss)
    nil
    (progn
      ;; 采样最多 60 块组件中心判断归属边界（兼顾大图速度）
      (setq sample-pts nil i 0 n (length blk-list))
      (while (< i n)
        (setq pt (cdr (assoc 10 (entget (nth i blk-list))))
              sample-pts (cons (pv:w2l pt ang) sample-pts)
              i (+ i (max 1 (/ n 60))))
      )
      (setq best-poly nil best-cnt 0 i 0 n (sslength ss))
      (while (< i n)
        (setq ent  (ssname ss i)
              wpts (pv:get-lwpoly-pts ent))
        (if (>= (length wpts) 3)
          (progn
            (setq lpts (mapcar '(lambda (p) (pv:w2l p ang)) wpts)
                  cnt  0)
            (foreach lp sample-pts
              (if (pv:pt-in-poly-p lp lpts) (setq cnt (1+ cnt)))
            )
            (if (> cnt best-cnt)
              (setq best-cnt cnt best-poly lpts)
            )
          )
        )
        (setq i (1+ i))
      )
      (if (>= best-cnt (max 1 (/ (length sample-pts) 2)))
        best-poly
        nil
      )
    )
  )
)

;; 检测组件阵列中的横向通道 (aisle-vs) 与竖向通道 (aisle-us) 中心线坐标及各自可用净半宽
;; 返回: (list aisle-us aisle-vs aisle-u-hw aisle-v-hw)
;;   aisle-u-hw / aisle-v-hw 元素格式: (coord . usable-half-width-mm)
(defun pv:detect-aisles (rows mod-dx mod-dy / gap-thr u-vals v-vals r it u-uniq v-uniq
                                              aisle-us aisle-vs aisle-u-hw aisle-v-hw prev cur gap ctr hw)
  (setq gap-thr 280.0 u-vals nil v-vals nil)
  (foreach r rows
    (setq v-vals (cons (nth 4 (car r)) v-vals))
    (foreach it r
      (setq u-vals (cons (nth 3 it) u-vals))
    )
  )
  ;; 对 U 坐标聚类去重（列容差 0.35 * mod-dx）
  (setq u-vals (pv:merge-sort u-vals '<) u-uniq nil)
  (foreach cur u-vals
    (if (or (null u-uniq) (> (abs (- cur (car u-uniq))) (* 0.35 mod-dx)))
      (setq u-uniq (cons cur u-uniq))
    )
  )
  (setq u-uniq (reverse u-uniq) aisle-us nil aisle-u-hw nil)
  (if (> (length u-uniq) 1)
    (progn
      (setq prev (car u-uniq))
      (foreach cur (cdr u-uniq)
        (setq gap (- cur prev mod-dx))
        (if (> gap gap-thr)
          (progn
            (setq ctr (/ (+ prev cur) 2.0)
                  hw  (max 30.0 (- (* 0.5 gap) 75.0))
                  aisle-us   (cons ctr aisle-us)
                  aisle-u-hw (cons (cons ctr hw) aisle-u-hw))
          )
        )
        (setq prev cur)
      )
    )
  )
  ;; 对 V 坐标（rows 已有序降序，转升序统计通道）
  (setq v-uniq (pv:merge-sort v-vals '<) aisle-vs nil aisle-v-hw nil)
  (if (> (length v-uniq) 1)
    (progn
      (setq prev (car v-uniq))
      (foreach cur (cdr v-uniq)
        (setq gap (- cur prev mod-dy))
        (if (> gap gap-thr)
          (progn
            (setq ctr (/ (+ prev cur) 2.0)
                  hw  (max 30.0 (- (* 0.5 gap) 75.0))
                  aisle-vs   (cons ctr aisle-vs)
                  aisle-v-hw (cons (cons ctr hw) aisle-v-hw))
          )
        )
        (setq prev cur)
      )
    )
  )
  (list (reverse aisle-us) (reverse aisle-vs) (reverse aisle-u-hw) (reverse aisle-v-hw))
)

;; 将按排分组的光伏组件合并为若干连续矩形块 (u0 u1 v0 v1)，供 A* 寻路极速做真实组件碰撞避让
(defun pv:build-mod-slabs (rows mod-dx mod-dy / slabs r cur-u0 cur-u1 v0 v1 it u0 u1)
  (setq slabs nil)
  (foreach r rows
    (if r
      (progn
        (setq v0     (- (nth 4 (car r)) (* 0.48 mod-dy))
              v1     (+ (nth 4 (car r)) (* 0.48 mod-dy))
              cur-u0 (- (nth 3 (car r)) (* 0.48 mod-dx))
              cur-u1 (+ (nth 3 (car r)) (* 0.48 mod-dx)))
        (foreach it (cdr r)
          (setq u0 (- (nth 3 it) (* 0.48 mod-dx))
                u1 (+ (nth 3 it) (* 0.48 mod-dx)))
          (if (<= (- u0 cur-u1) 250.0)
            (setq cur-u1 (max cur-u1 u1))
            (setq slabs  (cons (list cur-u0 cur-u1 v0 v1) slabs)
                  cur-u0 u0
                  cur-u1 u1)
          )
        )
        (setq slabs (cons (list cur-u0 cur-u1 v0 v1) slabs))
      )
    )
  )
  (reverse slabs)
)

;; 判断多边形是否为轴对齐矩形（若是返回 (minu maxu minv maxv)，否则返回 nil，用于 O(1) 快速边界判定）
(defun pv:poly-rect-bbox (poly / n i a b ok)
  (if (= (length poly) 4)
    (progn
      (setq ok T i 0 n 4)
      (while (and ok (< i n))
        (setq a (nth i poly) b (nth (rem (1+ i) n) poly))
        (if (and (> (abs (- (car a) (car b))) 1.0)
                 (> (abs (- (cadr a) (cadr b))) 1.0))
          (setq ok nil)
        )
        (setq i (1+ i))
      )
      (if ok (pv:pts-bbox poly) nil)
    )
    nil
  )
)

;; 判断正交线段 p1-p2 是否穿越任何组件矩形块内部（留 45mm 边缘容差；优先纵坐标剪枝提速）
(defun pv:seg-hits-modules-p (p1 p2 mod-slabs / su0 su1 sv0 sv1 hit s)
  (setq su0 (min (car p1) (car p2))
        su1 (max (car p1) (car p2))
        sv0 (min (cadr p1) (cadr p2))
        sv1 (max (cadr p1) (cadr p2))
        hit nil)
  (while (and (not hit) mod-slabs)
    (setq s (car mod-slabs))
    (if (and (> sv1 (+ (nth 2 s) 45.0))
             (< sv0 (- (nth 3 s) 45.0))
             (> su1 (+ (nth 0 s) 45.0))
             (< su0 (- (nth 1 s) 45.0)))
      (setq hit T)
    )
    (setq mod-slabs (cdr mod-slabs))
  )
  hit
)

;; 点到多边形某边最近投影点，用于将区域外逆变器投影到区域边界内侧入口
(defun pv:project-pt-inside-poly (pt poly / px py n i a b ax ay bx by dx dy len2 tval qx qy
                                            d2 best-d2 best-q bb cx cy vx vy vlen cand)
  (if (pv:pt-in-poly-p pt poly)
    pt
    (progn
      (setq px (car pt) py (cadr pt)
            n (length poly) i 0 best-d2 1e30 best-q pt)
      (while (< i n)
        (setq a (nth i poly) b (nth (rem (1+ i) n) poly)
              ax (car a) ay (cadr a) bx (car b) by (cadr b)
              dx (- bx ax) dy (- by ay)
              len2 (+ (* dx dx) (* dy dy)))
        (if (< len2 1e-9)
          (setq qx ax qy ay)
          (progn
            (setq tval (/ (+ (* (- px ax) dx) (* (- py ay) dy)) len2))
            (if (< tval 0.0) (setq tval 0.0))
            (if (> tval 1.0) (setq tval 1.0))
            (setq qx (+ ax (* tval dx)) qy (+ ay (* tval dy)))
          )
        )
        (setq d2 (+ (* (- px qx) (- px qx)) (* (- py qy) (- py qy))))
        (if (< d2 best-d2)
          (setq best-d2 d2 best-q (list qx qy))
        )
        (setq i (1+ i))
      )
      ;; 向多边形中心微移 50mm 确保严格位于多边形内部
      (setq bb (pv:pts-bbox poly)
            cx (/ (+ (nth 0 bb) (nth 1 bb)) 2.0)
            cy (/ (+ (nth 2 bb) (nth 3 bb)) 2.0)
            vx (- cx (car best-q))
            vy (- cy (cadr best-q))
            vlen (sqrt (+ (* vx vx) (* vy vy))))
      (if (> vlen 1e-4)
        (progn
          (setq cand (list (+ (car best-q) (* 50.0 (/ vx vlen)))
                           (+ (cadr best-q) (* 50.0 (/ vy vlen)))))
          (if (pv:pt-in-poly-p cand poly) cand best-q)
        )
        best-q
      )
    )
  )
)

;; 判断线段 p1-p2 是否完全位于封闭多边形 poly 内部且不严格穿出边界
(defun pv:seg-inside-poly-p (p1 p2 poly / ok n i a b x1 y1 x2 y2 ts tv px py)
  (setq x1 (car p1) y1 (cadr p1)
        x2 (car p2) y2 (cadr p2))
  (if (< (distance p1 p2) 1e-3)
    T
    (progn
      ;; 1. 检查多处采样点位于多边形内（防止整段穿过凹槽外部）
      (setq ok T ts '(0.05 0.25 0.50 0.75 0.95))
      (while (and ok ts)
        (setq tv (car ts)
              px (+ x1 (* tv (- x2 x1)))
              py (+ y1 (* tv (- y2 y1))))
        (if (not (pv:pt-in-poly-p (list px py) poly))
          (setq ok nil)
        )
        (setq ts (cdr ts))
      )
      ;; 2. 检查线段不严格跨越任意边界边
      (if ok
        (progn
          (setq n (length poly) i 0)
          (while (and ok (< i n))
            (setq a (nth i poly) b (nth (rem (1+ i) n) poly))
            (if (pv:seg-intersect-p p1 p2 a b T)
              (setq ok nil)
            )
            (setq i (1+ i))
          )
        )
      )
      ok
    )
  )
)

;; 判断折线 pts 的每一段是否都在多边形 poly 内部（矩形边界走 O(1) 快速判定）
(defun pv:path-inside-poly-p (pts poly / rbb x0 x1 y0 y1 ok p)
  (setq rbb (pv:poly-rect-bbox poly)
        ok  T)
  (if rbb
    (progn
      (setq x0 (- (nth 0 rbb) 1.0) x1 (+ (nth 1 rbb) 1.0)
            y0 (- (nth 2 rbb) 1.0) y1 (+ (nth 3 rbb) 1.0))
      (while (and ok pts)
        (setq p (car pts))
        (if (or (< (car p) x0) (> (car p) x1) (< (cadr p) y0) (> (cadr p) y1))
          (setq ok nil)
        )
        (setq pts (cdr pts))
      )
    )
    (while (and ok pts (cdr pts))
      (if (not (pv:seg-inside-poly-p (car pts) (cadr pts) poly))
        (setq ok nil)
      )
      (setq pts (cdr pts))
    )
  )
  ok
)

;; 合并正交折线中的重复点与共线中间点
(defun pv:simplify-ortho-pts (pts / clean p res a b c)
  (setq clean nil)
  (foreach p pts
    (if (or (null clean) (> (distance p (car clean)) 1.0))
      (setq clean (cons p clean))
    )
  )
  (setq clean (reverse clean))
  (if (<= (length clean) 2)
    clean
    (progn
      (setq res (list (car clean)))
      (setq clean (cdr clean))
      (while (cdr clean)
        (setq a (car res) b (car clean) c (cadr clean))
        (if (or (and (< (abs (- (car a) (car b))) 1.0) (< (abs (- (car b) (car c))) 1.0))
                (and (< (abs (- (cadr a) (cadr b))) 1.0) (< (abs (- (cadr b) (cadr c))) 1.0)))
          nil ; 共线中间点跳过
          (setq res (cons b res))
        )
        (setq clean (cdr clean))
      )
      (reverse (cons (car clean) res))
    )
  )
)

;; 区域内受限正交 A* 网格寻路（应对 L 形/U 形/凹多边形屋面，确保绝不越出边界）
;; 构建完整“通道网络”坐标集及每条通道的实际可用净半宽（内部运维通道 + 四周退距外圈通道）
;; 返回: (list chan-us chan-vs chan-u-hw chan-v-hw)
(defun pv:build-channel-net (aisle-us aisle-vs aisle-u-hw aisle-v-hw mod-bb mod-dx mod-dy route-poly
                             / pbb arr-u0 arr-u1 arr-v0 arr-v1
                               g-l g-r g-b g-t off-l off-r off-b off-t u-l u-r v-b v-t hw-l hw-r hw-b hw-t
                               raw-u-pairs raw-v-pairs dedup-pairs pu pv)
  (defun dedup-pairs (plst tol / sorted res item)
    (setq sorted (pv:merge-sort plst '(lambda (a b) (< (car a) (car b))))
          res    nil)
    (foreach item sorted
      (if (or (null res) (> (- (car item) (caar res)) tol))
        (setq res (cons item res))
        ;; 合并极近通道时保留更宽的净半宽
        (if (> (cdr item) (cdar res))
          (setq res (cons item (cdr res)))
        )
      )
    )
    (reverse res)
  )

  (setq pbb    (if route-poly (pv:pts-bbox route-poly) mod-bb)
        arr-u0 (- (nth 0 mod-bb) (* 0.5 mod-dx))
        arr-u1 (+ (nth 1 mod-bb) (* 0.5 mod-dx))
        arr-v0 (- (nth 2 mod-bb) (* 0.5 mod-dy))
        arr-v1 (+ (nth 3 mod-bb) (* 0.5 mod-dy))
        ;; 计算阵列四周边际退距净宽，将外圈通道中心精准放在退距带中线，并记录其真实可用净半宽
        g-l    (- arr-u0 (nth 0 pbb))
        g-r    (- (nth 1 pbb) arr-u1)
        g-b    (- arr-v0 (nth 2 pbb))
        g-t    (- (nth 3 pbb) arr-v1)
        off-l  (if (>= g-l 60.0) (min (* 0.5 g-l) 320.0) 120.0)
        off-r  (if (>= g-r 60.0) (min (* 0.5 g-r) 320.0) 120.0)
        off-b  (if (>= g-b 60.0) (min (* 0.5 g-b) 320.0) 120.0)
        off-t  (if (>= g-t 60.0) (min (* 0.5 g-t) 320.0) 120.0)
        u-l    (- arr-u0 off-l)
        u-r    (+ arr-u1 off-r)
        v-b    (- arr-v0 off-b)
        v-t    (+ arr-v1 off-t)
        hw-l   (max 15.0 (if (> off-l 90.0) (- off-l 65.0) (* 0.35 off-l)))
        hw-r   (max 15.0 (if (> off-r 90.0) (- off-r 65.0) (* 0.35 off-r)))
        hw-b   (max 15.0 (if (> off-b 90.0) (- off-b 65.0) (* 0.35 off-b)))
        hw-t   (max 15.0 (if (> off-t 90.0) (- off-t 65.0) (* 0.35 off-t)))
        raw-u-pairs (append aisle-u-hw (list (cons u-l hw-l) (cons u-r hw-r)))
        raw-v-pairs (append aisle-v-hw (list (cons v-b hw-b) (cons v-t hw-t))))

  ;; 仅保留真实运维通道与屋面四周退距走廊（障碍物外缘绕行线在 A* 网格中动态注入，避免截断相邻通道区间）
  (setq pu (dedup-pairs raw-u-pairs 160.0)
        pv (dedup-pairs raw-v-pairs 160.0))
  (list (mapcar 'car pu) (mapcar 'car pv) pu pv)
)

;; 查找某坐标值对应的最近通道（左/右或下/上）边界: 返回 (list prev-chan next-chan)
(defun pv:bracket-channels (chans val / lo hi c)
  (setq lo nil hi nil)
  (foreach c chans
    (if (<= c (+ val 40.0)) (setq lo c))
    (if (and (null hi) (>= c (- val 40.0))) (setq hi c))
  )
  (list (if lo lo (- val 1e9))
        (if hi hi (+ val 1e9)))
)

;; 严格沿通道网络 + 本排排缝(支架背面) + 组件真实碰撞避让的极速正交 A* 最短路径算法
;; 优化: 取消障碍物扫描、矩形边界 O(1) 判定、网格去重瘦身、防重复入队
(defun pv:grid-route-in-poly (p-start p-end poly chan-us chan-vs mod-slabs mod-dx mod-dy
                              / bb rect-bb minu maxu minv maxv raw-u raw-v tmp-u tmp-v must-u must-v p
                                dedup-coords us vs nu nv find-ci
                                sc sr ec er start-id end-id
                                st-u-br st-v-br inv-u-br inv-v-br
                                st-ul st-ur st-vb st-vt inv-ul inv-ur inv-vb inv-vt
                                open-lst new-open removed closed gmap pmap iter found
                                best-item it cur-id cur-g cr cc cur-pt
                                dirs d nr nc nb-id nb-pt in-ok seg-d seg-lo seg-hi
                                is-chan is-exit-v is-exit-v2 is-exit-h is-inv-last hits-mod
                                av au edge-w ng h-est old-g old-open
                                path back-id x y)
  (defun dedup-coords (lst must-lst tol / sorted res v keep-p m)
    (setq sorted (pv:merge-sort (append must-lst lst) '<)
          res    nil)
    (foreach v sorted
      (setq keep-p nil)
      (foreach m must-lst
        (if (< (abs (- v m)) 1e-2) (setq keep-p T))
      )
      (if (or (null res) keep-p (> (- v (car res)) tol))
        (setq res (cons v res))
      )
    )
    (reverse res)
  )

  (defun find-ci (lst val / i res best-d x)
    (setq i 0 res 0 best-d 1e30)
    (foreach x lst
      (if (< (abs (- x val)) best-d)
        (setq best-d (abs (- x val)) res i)
      )
      (setq i (1+ i))
    )
    res
  )

  (setq rect-bb (pv:poly-rect-bbox poly)
        bb      (if rect-bb rect-bb (pv:pts-bbox poly))
        minu    (nth 0 bb) maxu (nth 1 bb)
        minv    (nth 2 bb) maxv (nth 3 bb)
        st-u-br (pv:bracket-channels chan-us (car p-start))
        st-v-br (pv:bracket-channels chan-vs (cadr p-start))
        inv-u-br (pv:bracket-channels chan-us (car p-end))
        inv-v-br (pv:bracket-channels chan-vs (cadr p-end))
        st-ul   (car st-u-br)  st-ur  (cadr st-u-br)
        st-vb   (car st-v-br)  st-vt  (cadr st-v-br)
        inv-ul  (car inv-u-br) inv-ur (cadr inv-u-br)
        inv-vb  (car inv-v-br) inv-vt (cadr inv-v-br)
        raw-u   chan-us
        raw-v   chan-vs)

  ;; 仅对非矩形/凹多边形注入边界拐角内偏坐标，常规矩形屋面直接走精简通道网格提速数倍
  (if (null rect-bb)
    (foreach p poly
      (setq raw-u (cons (+ (car p) 120.0) (cons (- (car p) 120.0) raw-u))
            raw-v (cons (+ (cadr p) 120.0) (cons (- (cadr p) 120.0) raw-v)))
    )
  )
  (setq must-u (append (list (car p-start) (car p-end)) chan-us)
        must-v (append (list (cadr p-start) (cadr p-end)) chan-vs)
        tmp-u  nil)
  (foreach x raw-u
    (if (and (>= x minu) (<= x maxu)) (setq tmp-u (cons x tmp-u)))
  )
  (setq tmp-v nil)
  (foreach y raw-v
    (if (and (>= y minv) (<= y maxv)) (setq tmp-v (cons y tmp-v)))
  )
  (setq us (dedup-coords tmp-u must-u
                         (max 280.0 (/ (- maxu minu) 14.0)))
        vs (dedup-coords tmp-v must-v
                         (max 280.0 (/ (- maxv minv) 14.0)))
        nu (length us)
        nv (length vs)
        sc (find-ci us (car p-start))
        sr (find-ci vs (cadr p-start))
        ec (find-ci us (car p-end))
        er (find-ci vs (cadr p-end))
        start-id (+ (* sr nu) sc)
        end-id   (+ (* er nu) ec)
        open-lst (list (cons start-id 0.0))
        closed   nil
        gmap     (list (cons start-id 0.0))
        pmap     nil
        iter     0
        found    nil
        dirs     '((1 0) (-1 0) (0 1) (0 -1)))

  (while (and open-lst (not found) (< iter 450))
    (setq iter (1+ iter))
    ;; open-lst 元素为 (node-id . f-score)，唯一键免重复入队膨胀
    (setq best-item (car open-lst))
    (foreach it (cdr open-lst)
      (if (< (cdr it) (cdr best-item)) (setq best-item it))
    )
    (setq new-open nil removed nil)
    (foreach it open-lst
      (if (and (not removed) (= (car it) (car best-item)))
        (setq removed T)
        (setq new-open (cons it new-open))
      )
    )
    (setq open-lst new-open
          cur-id   (car best-item))
    (if (= cur-id end-id)
      (setq found T)
      (if (not (member cur-id closed))
        (progn
          (setq closed (cons cur-id closed)
                cur-g  (cdr (assoc cur-id gmap))
                cr     (/ cur-id nu)
                cc     (rem cur-id nu)
                cur-pt (list (nth cc us) (nth cr vs)))
          (foreach d dirs
            (setq nc (+ cc (car d))
                  nr (+ cr (cadr d)))
            (if (and (>= nc 0) (< nc nu) (>= nr 0) (< nr nv))
              (progn
                (setq nb-id (+ (* nr nu) nc))
                (if (not (member nb-id closed))
                  (progn
                    (setq nb-pt (list (nth nc us) (nth nr vs))
                          in-ok (if rect-bb
                                  (and (>= (car nb-pt) (- minu 1.0)) (<= (car nb-pt) (+ maxu 1.0))
                                       (>= (cadr nb-pt) (- minv 1.0)) (<= (cadr nb-pt) (+ maxv 1.0)))
                                  (and (or (= nb-id end-id) (pv:pt-in-poly-p nb-pt poly))
                                       (pv:seg-inside-poly-p cur-pt nb-pt poly))))
                    (if in-ok
                      (progn
                        (setq seg-d       (+ (abs (- (car nb-pt) (car cur-pt)))
                                             (abs (- (cadr nb-pt) (cadr cur-pt))))
                              is-chan     nil
                              is-exit-v   nil
                              is-exit-v2  nil
                              is-exit-h   nil
                              is-inv-last nil
                              hits-mod    (pv:seg-hits-modules-p cur-pt nb-pt mod-slabs))
                        (if (= (cadr d) 0)
                          ;; 水平段
                          (progn
                            (setq seg-lo (min (car cur-pt) (car nb-pt))
                                  seg-hi (max (car cur-pt) (car nb-pt)))
                            (foreach av chan-vs
                              (if (< (abs (- (cadr cur-pt) av)) 130.0) (setq is-chan T))
                            )
                            ;; 合法出线 B: 沿起点所在排排缝(支架背面)向左/右走到最近通道口
                            (if (and (< (abs (- (cadr cur-pt) (cadr p-start))) 60.0)
                                     (>= seg-lo (- st-ul 60.0))
                                     (<= seg-hi (+ st-ur 60.0)))
                              (setq is-exit-h T)
                            )
                            ;; 合法入线: 仅在逆变器邻近单跨通道内做最后 1 步短直交接入
                            (if (and (< (abs (- (cadr cur-pt) (cadr p-end))) 60.0)
                                     (>= seg-lo (- inv-ul 60.0))
                                     (<= seg-hi (+ inv-ur 60.0))
                                     (or (not hits-mod) (<= seg-d (* 2.6 mod-dx))))
                              (setq is-inv-last T)
                            )
                          )
                          ;; 竖直段
                          (progn
                            (setq seg-lo (min (cadr cur-pt) (cadr nb-pt))
                                  seg-hi (max (cadr cur-pt) (cadr nb-pt)))
                            (foreach au chan-us
                              (if (< (abs (- (car cur-pt) au)) 130.0) (setq is-chan T))
                            )
                            ;; 合法出线 A: 起点垂直 1 步直接进紧邻横向通道（不跨邻排 1.10；跨 1 排 2.40）
                            (if (and (< (abs (- (car cur-pt) (car p-start))) 60.0)
                                     (>= seg-lo (- st-vb 60.0))
                                     (<= seg-hi (+ st-vt 60.0)))
                              (cond
                                ((<= seg-d (* 1.15 mod-dy)) (setq is-exit-v  T))
                                ((<= seg-d (* 2.35 mod-dy)) (setq is-exit-v2 T))
                              )
                            )
                            ;; 合法入线: 仅在逆变器邻近单跨通道内做最后 1 步短直交接入
                            (if (and (< (abs (- (car cur-pt) (car p-end))) 60.0)
                                     (>= seg-lo (- inv-vb 60.0))
                                     (<= seg-hi (+ inv-vt 60.0))
                                     (or (not hits-mod) (<= seg-d (* 2.6 mod-dy))))
                              (setq is-inv-last T)
                            )
                          )
                        )
                        ;; 严格通道优先权值分级（杜绝穿越组件）
                        (setq edge-w
                          (cond
                            ((and is-chan (not hits-mod))     seg-d)          ; 真通道干道（最优 1.00）
                            (is-exit-v                        (* 1.10 seg-d)) ; 起点垂直直接进紧邻横向通道
                            (is-exit-h                        (* 1.15 seg-d)) ; 起点沿本排排缝进最近竖向通道
                            ((and is-inv-last (not hits-mod)) (* 1.15 seg-d)) ; 逆变器无遮挡短入线
                            ((not hits-mod)                   (* 1.28 seg-d)) ; 屋面空地
                            (is-inv-last                      (* 2.20 seg-d)) ; 逆变器紧邻组件时的最后短接入
                            (is-exit-v2                       (* 2.40 seg-d)) ; 中间排迫不得已跨1邻排进通道
                            (T                                (* 15.0 seg-d)) ; 穿越其他组件矩形（强惩罚避让）
                          )
                        )
                        (setq ng    (+ cur-g edge-w)
                              old-g (assoc nb-id gmap))
                        (if (or (null old-g) (< ng (cdr old-g)))
                          (progn
                            (setq gmap     (if old-g
                                             (subst (cons nb-id ng) old-g gmap)
                                             (cons (cons nb-id ng) gmap))
                                  pmap     (if (assoc nb-id pmap)
                                             (subst (cons nb-id cur-id) (assoc nb-id pmap) pmap)
                                             (cons (cons nb-id cur-id) pmap))
                                  h-est    (* 0.99 (+ (abs (- (car p-end) (car nb-pt)))
                                                      (abs (- (cadr p-end) (cadr nb-pt)))))
                                  old-open (assoc nb-id open-lst)
                                  open-lst (if old-open
                                             (subst (cons nb-id (+ ng h-est)) old-open open-lst)
                                             (cons (cons nb-id (+ ng h-est)) open-lst)))
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )

  (if found
    (progn
      (setq path nil back-id end-id)
      (while back-id
        (setq cr (/ back-id nu) cc (rem back-id nu)
              path (cons (list (nth cc us) (nth cr vs)) path)
              back-id (if (assoc back-id pmap) (cdr (assoc back-id pmap)) nil))
      )
      (pv:simplify-ortho-pts (append (list p-start) path (list p-end)))
    )
    nil
  )
)

;; 查找某坐标对应的通道实际可用净半宽（若不在通道上返回 nil）
(defun pv:lookup-chan-hw (hw-pairs val / best-hw best-d item d)
  (setq best-hw nil best-d 135.0)
  (foreach item hw-pairs
    (setq d (abs (- val (car item))))
    (if (< d best-d)
      (setq best-d d best-hw (cdr item))
    )
  )
  best-hw
)

;; 通道净宽感知的并行偏移与末段清洁接入引擎：
;;   1) 对每条落在通道上的段按该通道真实可用净半宽等比压缩偏移，确保最外侧正/负极线 100% 留在通道内、绝不压盖组件
;;   2) 主干严格沿通道走至逆变器正对处后再做最后一步短折接入 term-l，彻底杜绝上游提前偏离通道
(defun pv:apply-ortho-offset (pts off max-req-half chan-u-hw chan-v-hw poly term-l mod-slabs
                              / try-shift route-ok-p res)
  (defun route-ok-p (r)
    (and (or (null poly) (pv:path-inside-poly-p r poly))
         (pv:verify-route-compliance r mod-slabs))
  )
  (defun try-shift (raw-pts d / n segs i a b is-h chw s0 out-pts k cur nxt px py last-seg last-pt)
    (setq n (length raw-pts))
    (if (< n 2)
      raw-pts
      (progn
        ;; 逐段识别是否落在通道上，并按该通道真实净半宽等比限幅偏移
        (setq segs nil i 0)
        (while (< i (1- n))
          (setq a    (nth i raw-pts)
                b    (nth (1+ i) raw-pts)
                is-h (<= (abs (- (cadr b) (cadr a))) (abs (- (car b) (car a))))
                chw  (if is-h
                       (pv:lookup-chan-hw chan-v-hw (cadr a))
                       (pv:lookup-chan-hw chan-u-hw (car a))))
          (cond
            ;; 若末段是非通道短接入段，直接对准圆周端子坐标，各路电缆平行直交收口于逆变器圆边不穿圆心
            ((and (= i (- n 2)) (not is-h) (null chw))
             (setq s0 (- (car term-l) (car a))))
            ((and (= i (- n 2)) is-h (null chw))
             (setq s0 (- (cadr term-l) (cadr a))))
            ((or (= i 0) (null chw) (< (abs d) 1e-3))
             (setq s0 0.0))
            ((and (> max-req-half chw) (> max-req-half 1e-3))
             (setq s0 (* d (/ chw max-req-half))))
            (T
             (setq s0 (max (- chw) (min chw d))))
          )
          (setq segs (cons (list is-h
                                 (if is-h (+ (cadr a) s0) (+ (car a) s0))
                                 a b)
                           segs)
                i (1+ i))
        )
        (setq segs (reverse segs))
        (if (= (length segs) 1)
          (progn
            (setq last-seg (car segs))
            (if (car last-seg)
              (pv:simplify-ortho-pts (list (car raw-pts) (list (car term-l) (cadr (car raw-pts))) term-l))
              (pv:simplify-ortho-pts (list (car raw-pts) (list (car (car raw-pts)) (cadr term-l)) term-l))
            )
          )
          (progn
            ;; 计算相邻偏移段之间的正交拐点
            (setq out-pts (list (car raw-pts))
                  k 0)
            (while (< k (1- (length segs)))
              (setq cur (nth k segs)
                    nxt (nth (1+ k) segs))
              (cond
                ((and (car cur) (not (car nxt)))
                 (setq px (cadr nxt) py (cadr cur)))
                ((and (not (car cur)) (car nxt))
                 (setq px (cadr cur) py (cadr nxt)))
                (T
                 (setq px (car (nth 3 cur)) py (cadr (nth 3 cur))))
              )
              (setq out-pts (cons (list px py) out-pts)
                    k (1+ k))
            )
            ;; 关键修复: 保持最后一条通道段严格走到逆变器对应坐标，再在逆变器旁做最后一步短折接入 term-l！
            (setq last-seg (last segs)
                  last-pt  (if (car last-seg)
                             (list (car term-l) (cadr last-seg))
                             (list (cadr last-seg) (cadr term-l))))
            (setq out-pts (cons last-pt out-pts))
            (pv:simplify-ortho-pts (reverse (cons term-l out-pts)))
          )
        )
      )
    )
  )
  (setq res (try-shift pts off))
  (if (not (route-ok-p res))
    (progn
      (setq res (try-shift pts (* 0.5 off)))
      (if (not (route-ok-p res))
        (setq res (try-shift pts 0.0))
      )
    )
  )
  res
)

;; 计算从出线端 exit-l 到逆变器 inv-l 的通道优先最短路径（含组件避让，极速版）
;; 返回: (list centerline-pts used-fallback-p)
(defun pv:route-homerun-in-boundary (exit-l inv-l bound-lpts chan-us chan-vs mod-slabs mod-dx mod-dy
                                     / inv-in has-ext best-path used-fb)
  ;; 若逆变器位于边界外，先投影到边界内侧入口，主干严格在区域内沿通道走线，末端短直连逆变器
  (setq has-ext nil
        inv-in  inv-l
        used-fb nil)
  (if (and bound-lpts (not (pv:pt-in-poly-p inv-l bound-lpts)))
    (setq inv-in  (pv:project-pt-inside-poly inv-l bound-lpts)
          has-ext T)
  )

  ;; 首选: 通道网络 + 本排排缝 + 组件避让极速 A* 最短路径
  (setq best-path
    (if bound-lpts
      (pv:grid-route-in-poly exit-l inv-in bound-lpts chan-us chan-vs mod-slabs mod-dx mod-dy)
      nil
    )
  )

  ;; 极端兜底（仅在极窄/退化多边形中通道网不可达时触发）
  (if (null best-path)
    (progn
      (setq used-fb T
            best-path (pv:simplify-ortho-pts (list exit-l (list (car inv-in) (cadr exit-l)) inv-in)))
      (if (and bound-lpts (not (pv:path-inside-poly-p best-path bound-lpts)))
        (setq best-path (pv:simplify-ortho-pts (list exit-l (list (car exit-l) (cadr inv-in)) inv-in)))
      )
    )
  )

  ;; 若逆变器点在区域外侧墙边，补接最后一段短引入线
  (if has-ext
    (setq best-path (pv:simplify-ortho-pts (append best-path (list inv-l))))
  )
  (list best-path used-fb)
)

;; 校核实际绘出的单根汇流线是否合规（除首段合法出线/排缝与末段逆变器短接入外，所有干线段无压盖组件）
;; 返回 T 表示严格合规，nil 表示存在穿越组件段
(defun pv:verify-route-compliance (pts mod-slabs / n i a b ok)
  (setq n (length pts) ok T i 1)
  (while (and ok (< i (- n 2)))
    (setq a (nth i pts) b (nth (1+ i) pts))
    (if (pv:seg-hits-modules-p a b mod-slabs)
      (setq ok nil)
    )
    (setq i (1+ i))
  )
  ok
)

;; 1D 扫描线统计全部通道段的最大并发直流电缆根数（用于精确推荐桥架/线槽规格）
;; all-routes: 每根直流电缆（正极/负极各自独立一条）的局部坐标点列列表
(defun pv:tally-channel-traffic (all-routes / buckets r i n a b key lo hi entry
                                             iv evts cur-c max-c e-lst)
  (setq buckets nil)
  (foreach r all-routes
    (setq n (length r) i 0)
    (while (< i (1- n))
      (setq a (nth i r) b (nth (1+ i) r))
      (if (> (+ (abs (- (car b) (car a))) (abs (- (cadr b) (cadr a)))) 250.0)
        (progn
          (if (<= (abs (- (cadr b) (cadr a))) (abs (- (car b) (car a))))
            (setq key (strcat "H_" (itoa (fix (/ (+ (cadr a) (if (>= (cadr a) 0.0) 150.0 -150.0)) 300.0))))
                  lo  (min (car a) (car b))
                  hi  (max (car a) (car b)))
            (setq key (strcat "V_" (itoa (fix (/ (+ (car a) (if (>= (car a) 0.0) 150.0 -150.0)) 300.0))))
                  lo  (min (cadr a) (cadr b))
                  hi  (max (cadr a) (cadr b)))
          )
          (setq entry (assoc key buckets))
          (if entry
            (setq buckets (subst (cons key (cons (list lo hi) (cdr entry))) entry buckets))
            (setq buckets (cons (cons key (list (list lo hi))) buckets))
          )
        )
      )
      (setq i (1+ i))
    )
  )
  ;; 对每条通道桶做扫描线求最大并发电缆根数
  (setq max-c 0)
  (foreach entry buckets
    (setq evts nil)
    (foreach iv (cdr entry)
      (setq evts (cons (list (car iv) 1) (cons (list (cadr iv) -1) evts)))
    )
    (setq evts (pv:merge-sort evts
                 '(lambda (x y)
                    (if (< (abs (- (car x) (car y))) 1.0)
                      (< (cadr x) (cadr y))
                      (< (car x) (car y))
                    )
                  ))
          cur-c 0)
    (foreach e-lst evts
      (setq cur-c (+ cur-c (cadr e-lst)))
      (if (> cur-c max-c) (setq max-c cur-c))
    )
  )
  max-c
)

;; 根据主通道最大并发根数与电缆截面(mm2)，按 <= 40% 规范填充率推荐标准镀锌桥架/线槽规格
;; 返回: (list tray-spec-str fill-pct)
(defun pv:recommend-tray-size (max-cables cable-area / cab-od-area req-area catalog chosen it)
  ;; PV1-F 典型单芯外径截面积 (mm2): 4mm2≈6.2mm(30.2), 6mm2≈7.0mm(38.5), 10mm2≈8.2mm(52.8)
  (setq cab-od-area (cond ((<= cable-area 4.1) 30.2)
                          ((<= cable-area 6.1) 38.5)
                          (T                   52.8))
        req-area    (/ (* (max 1 max-cables) cab-od-area) 0.40)
        catalog     '(("50x50"   . 2500.0)
                      ("100x50"  . 5000.0)
                      ("100x100" . 10000.0)
                      ("150x100" . 15000.0)
                      ("200x100" . 20000.0)
                      ("300x100" . 30000.0)
                      ("400x100" . 40000.0)
                      ("400x150" . 60000.0)
                      ("600x150" . 90000.0))
        chosen      nil)
  (foreach it catalog
    (if (and (null chosen) (>= (cdr it) req-area))
      (setq chosen it)
    )
  )
  (if (null chosen) (setq chosen (last catalog)))
  (list (car chosen)
        (* 100.0 (/ (* (max 1 max-cables) cab-od-area) (cdr chosen))))
)

;; 铜导体在工作温度 T(℃) 下的电阻率 ρ_T (Ω·mm2/m)
;; 公式: ρ_T = 0.01724 * [1 + 0.00393 * (T - 20)]
(defun pv:rho-at-temp (temp-c)
  (* 0.01724 (+ 1.0 (* 0.00393 (- temp-c 20.0))))
)

;; 根据单块组件功率 Wp 自动匹配典型参考工作电压 Vmp(V) 与工作电流 Imp(A)
(defun pv:estimate-vmp-imp (wp / vmp)
  (setq vmp
    (cond
      ((<= wp 555.0) 41.8)
      ((<= wp 585.0) 41.5)
      ((<= wp 605.0) 42.5)
      ((<= wp 635.0) 43.2)
      ((<= wp 675.0) 38.2)
      ((<= wp 720.0) 40.5)
      (T             41.5)
    )
  )
  (list vmp (/ wp vmp))
)

;; 计算单串直流电压降百分比 (%) — 依据工作温度 *PV-CABLE-TEMP* 自动修正 ρ_T
;; loop-m = 串内跳线 + 正极引出 + 负极引出（已含往返全回路，不再乘 2）
(defun pv:calc-string-vdrop (mod-cnt vmp imp loop-m area / u-str rho)
  (setq u-str (* (max 1 mod-cnt) vmp)
        rho   (pv:rho-at-temp (if *PV-CABLE-TEMP* *PV-CABLE-TEMP* 70.0)))
  (if (and (> u-str 1e-3) (> area 1e-3) (> loop-m 0.0))
    (* 100.0 (/ (* imp rho loop-m) (* area u-str)))
    0.0
  )
)

;; 计算单串峰值直流线损功率 (W): ΔP = Imp^2 * ρ_T * L_loop / S
(defun pv:calc-string-loss-w (imp loop-m area / rho)
  (setq rho (pv:rho-at-temp (if *PV-CABLE-TEMP* *PV-CABLE-TEMP* 70.0)))
  (if (and (> area 1e-3) (> loop-m 0.0))
    (/ (* imp imp rho loop-m) area)
    0.0
  )
)


;;; ============================================================================
;;; 本区域已有逆变器/接线清理 + 防重叠标注 + 本区装机概览框
;;; ============================================================================

;; 提取 TEXT / CIRCLE 实体的所有有效参考点（修复居中文字组码 11 与组码 10 差异导致的漏删！）
(defun pv:ent-ref-pts (ed / etype pts p10 p11 hj vj)
  (setq etype (cdr (assoc 0 ed))
        pts   nil
        p10   (cdr (assoc 10 ed)))
  (if (= etype "TEXT")
    (progn
      (setq hj  (if (assoc 72 ed) (cdr (assoc 72 ed)) 0)
            vj  (if (assoc 73 ed) (cdr (assoc 73 ed)) 0)
            p11 (cdr (assoc 11 ed)))
      (if (and p11 (or (/= hj 0) (/= vj 0)))
        (setq pts (cons p11 pts))
      )
      (if p10 (setq pts (cons p10 pts)))
    )
    (if p10 (setq pts (cons p10 pts)))
  )
  pts
)

;; 读取实体 PVHELPER 扩展数据列表（无则返回 nil）
(defun pv:get-pv-xdata (ent / ed xd)
  (setq ed (entget ent '("PVHELPER"))
        xd (cdr (assoc -3 ed)))
  (if xd (cdr (assoc "PVHELPER" xd)) nil)
)

;; 内部辅助: 基于区域边界矩形快判 + 包围盒剪枝构造 O(1) 区域命中检测闭包（大幅提速多屋面大图扫描）
(defun pv:make-area-bounds (bound-lpts mod-bb pad / rbb bbb mu0 mu1 mv0 mv1)
  (setq mu0 (- (nth 0 mod-bb) pad)
        mu1 (+ (nth 1 mod-bb) pad)
        mv0 (- (nth 2 mod-bb) pad)
        mv1 (+ (nth 3 mod-bb) pad)
        rbb (if bound-lpts (pv:poly-rect-bbox bound-lpts) nil)
        bbb (if bound-lpts (if rbb rbb (pv:pts-bbox bound-lpts)) nil))
  (list rbb bbb mu0 mu1 mv0 mv1)
)

(defun pv:pt-in-area-fast (wpt ang bound-lpts ab / lp u v rbb bbb)
  (setq lp  (pv:w2l wpt ang)
        u   (car lp)
        v   (cadr lp)
        rbb (nth 0 ab)
        bbb (nth 1 ab))
  (cond
    ;; 命中组件扩展外包盒（O(1)）
    ((and (>= u (nth 2 ab)) (<= u (nth 3 ab)) (>= v (nth 4 ab)) (<= v (nth 5 ab))) T)
    ;; 无多边形边界则直接返回 nil
    ((null bound-lpts) nil)
    ;; 矩形边界直接 O(1) 比较，免去射线法
    (rbb (and (>= u (nth 0 rbb)) (<= u (nth 1 rbb)) (>= v (nth 2 rbb)) (<= v (nth 3 rbb))))
    ;; 异形边界先用包围盒 O(1) 剪枝，再做精确射线法
    ((and (>= u (nth 0 bbb)) (<= u (nth 1 bbb)) (>= v (nth 2 bbb)) (<= v (nth 3 bbb)))
     (pv:pt-in-poly-p lp bound-lpts))
    (T nil)
  )
)

;; 检测当前区域内已有的最小逆变器编号（同一屋面反复重排时自动沿用原编号如 1#INV，不乱跳号）
(defun pv:find-existing-inv-in-area (bound-lpts mod-bb ang mod-min
                                     / pad ab ss n i e pts hit app-xd inv-nm found)
  (setq pad (if bound-lpts (* 0.5 mod-min) (* 1.5 mod-min))
        ab  (pv:make-area-bounds bound-lpts mod-bb pad))
  (setq found nil
        ss    (ssget "_X" '((0 . "LWPOLYLINE") (8 . "PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D"))))
  (if ss
    (progn
      (setq n (sslength ss) i 0)
      (while (< i n)
        (setq e   (ssname ss i)
              pts (pv:get-lwpoly-pts e)
              hit nil)
        (foreach p pts
          (if (and (not hit) (pv:pt-in-area-fast p ang bound-lpts ab)) (setq hit T))
        )
        (if hit
          (progn
            (setq app-xd (pv:get-pv-xdata e))
            (if (and app-xd (>= (length app-xd) 6))
              (progn
                (setq inv-nm (cdr (nth 5 app-xd)))
                (if (and inv-nm (/= inv-nm "") (/= inv-nm "-") (not (member inv-nm found)))
                  (setq found (cons inv-nm found))
                )
              )
            )
          )
        )
        (setq i (1+ i))
      )
    )
  )
  (if found
    (car (pv:merge-sort found 'pv:natural-lt))
    nil
  )
)

;; 只读预检当前区域内已有旧组串、汇流线、逆变器数量与原起始逆变器编号（单遍扫描 + O(1) 快判）
;; 返回 (list str-cnt hr-cnt inv-cnt first-inv-name)
(defun pv:scan-existing-in-area (bound-lpts mod-bb ang mod-min
                                 / pad ab ss n i e ed lyr pts p hit
                                   app-xd xd0 xd1 inv-nm str-cnt hr-cnt inv-names str-inv-names ref-pts rp)
  (setq pad           (if bound-lpts (* 0.5 mod-min) (* 1.5 mod-min))
        ab            (pv:make-area-bounds bound-lpts mod-bb pad)
        str-cnt       0
        hr-cnt        0
        inv-names     nil
        str-inv-names nil)

  ;; 1) 统计组串多段线与汇流线（含正/负极双图层与单线示意层），并同步记录归属逆变器名
  (setq ss (ssget "_X" '((0 . "LWPOLYLINE") (8 . "PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D,PV_INVERTER,PV_DC_POS,PV_DC_NEG,PV_INVERTER_LINE"))))
  (if ss
    (progn
      (setq n (sslength ss) i 0)
      (while (< i n)
        (setq e   (ssname ss i)
              ed  (entget e)
              lyr (cdr (assoc 8 ed))
              pts (pv:get-lwpoly-pts e)
              hit nil)
        (foreach p pts
          (if (and (not hit) (pv:pt-in-area-fast p ang bound-lpts ab)) (setq hit T))
        )
        (if hit
          (progn
            (setq app-xd (pv:get-pv-xdata e)
                  xd0    (if (and app-xd (>= (length app-xd) 1)) (cdr (nth 0 app-xd)) nil)
                  xd1    (if (and app-xd (>= (length app-xd) 2)) (cdr (nth 1 app-xd)) nil))
            (cond
              ;; 新版加粗逆变器圆标 (LWPOLYLINE + INV_ICON XDATA) 计入逆变器台数，不误算作汇流线
              ((and (= lyr "PV_INVERTER") (= xd0 "INV_ICON"))
               (setq inv-nm (if (and xd1 (/= xd1 "")) xd1 (strcat "@INVP_" (itoa i))))
               (if (not (member inv-nm inv-names)) (setq inv-names (cons inv-nm inv-names)))
              )
              ((member lyr '("PV_INVERTER" "PV_DC_POS" "PV_DC_NEG" "PV_INVERTER_LINE"))
               (setq hr-cnt (1+ hr-cnt))
              )
              (T
               (setq str-cnt (1+ str-cnt))
               (if (and app-xd (>= (length app-xd) 6))
                 (progn
                   (setq inv-nm (cdr (nth 5 app-xd)))
                   (if (and inv-nm (/= inv-nm "") (/= inv-nm "-"))
                     (progn
                       (if (not (member inv-nm inv-names)) (setq inv-names (cons inv-nm inv-names)))
                       (if (not (member inv-nm str-inv-names)) (setq str-inv-names (cons inv-nm str-inv-names)))
                     )
                   )
                 )
               )
              )
            )
          )
        )
        (setq i (1+ i))
      )
    )
  )

  ;; 2) 补充统计位于区域内的独立逆变器圆标 (PV_INVERTER CIRCLE)
  (setq ss (ssget "_X" '((0 . "CIRCLE") (8 . "PV_INVERTER"))))
  (if ss
    (progn
      (setq n (sslength ss) i 0)
      (while (< i n)
        (setq e       (ssname ss i)
              ed      (entget e)
              ref-pts (pv:ent-ref-pts ed)
              app-xd  (pv:get-pv-xdata e)
              xd0     (if (and app-xd (>= (length app-xd) 1)) (cdr (nth 0 app-xd)) nil)
              xd1     (if (and app-xd (>= (length app-xd) 2)) (cdr (nth 1 app-xd)) nil)
              hit     nil)
        (foreach rp ref-pts
          (if (and (not hit) (pv:pt-in-area-fast rp ang bound-lpts ab)) (setq hit T))
        )
        (if hit
          (progn
            (setq inv-nm (if (and (= xd0 "INV_ICON") xd1 (/= xd1 "")) xd1 (strcat "@INV_" (itoa i))))
            (if (not (member inv-nm inv-names))
              (setq inv-names (cons inv-nm inv-names))
            )
          )
        )
        (setq i (1+ i))
      )
    )
  )
  (list str-cnt hr-cnt (length inv-names)
        (if str-inv-names (car (pv:merge-sort str-inv-names 'pv:natural-lt)) nil))
)

;; 仅清除当前区域内已有的组串线、正负极与编号标注、逆变器图标、汇流线与分区概览框（O(1) 包围盒快判提速）
(defun pv:clear-strings-in-area (bound-lpts mod-bb ang mod-min mod-dy mark-r
                                 / pad ab in-area-p in-note-area-p locked-lyrs lyr-nm tbl
                                   ss n i e ed lyr pts hit app-xd xd0 xd1 inv-nm
                                   del-inv-pts del-inv-names ref-pts rp near-del
                                   txt-val cnt del-ok)
  ;; 检查相关图层是否被锁定
  (setq locked-lyrs nil)
  (foreach lyr-nm '("PV_STRING_A" "PV_STRING_B" "PV_STRING_C" "PV_STRING_D"
                    "PV_LABEL" "PV_INVERTER" "PV_DC_POS" "PV_DC_NEG" "PV_INVERTER_LINE")
    (setq tbl (tblsearch "LAYER" lyr-nm))
    (if (and tbl (/= 0 (logand 4 (cdr (assoc 70 tbl)))))
      (setq locked-lyrs (cons lyr-nm locked-lyrs))
    )
  )
  (if locked-lyrs
    (progn
      (princ "\n[警告] 以下图层已锁定，重排前无法自动清除其中的旧图元，请解锁后重试:")
      (foreach lyr-nm (reverse locked-lyrs) (princ (strcat " " lyr-nm)))
    )
  )

  (setq pad (if bound-lpts (* 0.5 mod-min) (* 1.5 mod-min))
        ab  (pv:make-area-bounds bound-lpts mod-bb pad))

  (defun in-area-p (wpt)
    (pv:pt-in-area-fast wpt ang bound-lpts ab)
  )

  ;; 分区概览框位于组件区上方 0.8*mod-dy 处，单独扩展上方检测区以兼容旧版无 XDATA 的概览框
  (defun in-note-area-p (wpt / lp)
    (setq lp (pv:w2l wpt ang))
    (or (in-area-p wpt)
        (and (>= (car lp) (- (nth 0 mod-bb) (* 1.0 mod-min)))
             (<= (car lp) (+ (nth 1 mod-bb) (* 4.0 mod-dy)))
             (>= (cadr lp) (- (nth 2 mod-bb) (* 0.5 mod-dy)))
             (<= (cadr lp) (+ (nth 3 mod-bb) (* 4.0 mod-dy)))))
  )

  (setq cnt 0 del-inv-pts nil del-inv-names nil)

  ;; 第 1 遍：清理本区域内的组串线与汇流线（正/负极双图层及单线示意层），并收集归属逆变器名称与端点
  (setq ss (ssget "_X" '((0 . "LWPOLYLINE") (8 . "PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D,PV_DC_POS,PV_DC_NEG,PV_INVERTER_LINE"))))
  (if ss
    (progn
      (setq n (sslength ss) i 0)
      (while (< i n)
        (setq e   (ssname ss i)
              ed  (entget e)
              lyr (cdr (assoc 8 ed))
              pts (pv:get-lwpoly-pts e)
              hit nil)
        ;; 检查多段线全部顶点（不再仅抽检 3 个点）
        (foreach p pts
          (if (and (not hit) (in-area-p p)) (setq hit T))
        )
        (if hit
          (progn
            (setq app-xd (pv:get-pv-xdata e))
            ;; 记录被删组串归属的逆变器名（第 6 项），即便未画汇流线也能精准删掉外墙逆变器
            (if (and app-xd (>= (length app-xd) 6))
              (progn
                (setq inv-nm (cdr (nth 5 app-xd)))
                (if (and inv-nm (/= inv-nm "") (/= inv-nm "-") (not (member inv-nm del-inv-names)))
                  (setq del-inv-names (cons inv-nm del-inv-names))
                )
              )
            )
            (if (member lyr '("PV_DC_POS" "PV_DC_NEG" "PV_INVERTER_LINE"))
              (setq del-inv-pts (cons (car pts) (cons (last pts) del-inv-pts)))
            )
            (if (entdel e) (setq cnt (1+ cnt)))
          )
        )
        (setq i (1+ i))
      )
    )
  )

  ;; 第 2 遍：清理本区域对应的分区概览框/标牌外框 (PV_LABEL) 与加粗逆变器圆标/旧版汇流线 (PV_INVERTER)
  (setq ss (ssget "_X" '((0 . "LWPOLYLINE") (8 . "PV_LABEL,PV_INVERTER"))))
  (if ss
    (progn
      (setq n (sslength ss) i 0)
      (while (< i n)
        (setq e      (ssname ss i)
              ed     (entget e)
              lyr    (cdr (assoc 8 ed))
              pts    (pv:get-lwpoly-pts e)
              app-xd (pv:get-pv-xdata e)
              xd0    (if (and app-xd (>= (length app-xd) 1)) (cdr (nth 0 app-xd)) nil)
              xd1    (if (and app-xd (>= (length app-xd) 2)) (cdr (nth 1 app-xd)) nil)
              hit    nil)
        (cond
          ((= lyr "PV_INVERTER")
           (if (and (= xd0 "INV_ICON") xd1 (member xd1 del-inv-names))
             (setq hit T)
           )
           (if (not hit)
             (foreach p pts
               (if (and (not hit) (in-area-p p)) (setq hit T))
             )
           )
           (if (and (not hit) del-inv-pts)
             (foreach p pts
               (foreach near-del del-inv-pts
                 (if (and (not hit)
                          (< (distance (list (car p) (cadr p)) (list (car near-del) (cadr near-del)))
                             (* mark-r 6.5)))
                   (setq hit T)
                 )
               )
             )
           )
          )
          (T ; PV_LABEL 外框（概览框与逆变器汇总标牌框）
           (if (and (= xd0 "AREA_NOTE") xd1 (member xd1 del-inv-names))
             (setq hit T)
           )
           (if (not hit)
             (foreach p pts
               (if (and (not hit) (in-note-area-p p)) (setq hit T))
             )
           )
          )
        )
        (if hit
          (if (entdel e) (setq cnt (1+ cnt)))
        )
        (setq i (1+ i))
      )
    )
  )

  ;; 第 3 遍：清理本区域内的正负极圆/文字、组串编号、概览/标牌文字及归属逆变器圆标/名称/功率（兼容 TEXT 与 MTEXT）
  (setq ss (ssget "_X" '((0 . "CIRCLE,TEXT,MTEXT") (8 . "PV_LABEL,PV_INVERTER"))))
  (if ss
    (progn
      (setq n (sslength ss) i 0)
      (while (< i n)
        (setq e       (ssname ss i)
              ed      (entget e)
              lyr     (cdr (assoc 8 ed))
              ref-pts (pv:ent-ref-pts ed)
              app-xd  (pv:get-pv-xdata e)
              xd0     (if (and app-xd (>= (length app-xd) 1)) (cdr (nth 0 app-xd)) nil)
              xd1     (if (and app-xd (>= (length app-xd) 2)) (cdr (nth 1 app-xd)) nil)
              txt-val (if (assoc 1 ed) (cdr (assoc 1 ed)) "")
              hit     nil)

        ;; 1) 任意有效参考点（含居中文字组码 11 与 MTEXT 插入点 10）落在区域内即命中
        (foreach rp ref-pts
          (if (and (not hit) (in-area-p rp)) (setq hit T))
        )

        ;; 2) PV_INVERTER 图层：按 XDATA 归属名、文字内容或近邻已删汇流端点精准命中（即使位于外墙且无汇流线！）
        (if (and (not hit) (= lyr "PV_INVERTER"))
          (progn
            (if (and (= xd0 "INV_ICON") xd1 (member xd1 del-inv-names))
              (setq hit T)
            )
            (if (and (not hit) (/= txt-val "") (member txt-val del-inv-names))
              (setq hit T)
            )
            (if (and (not hit) del-inv-pts)
              (foreach rp ref-pts
                (foreach near-del del-inv-pts
                  (if (and (not hit)
                           (< (distance (list (car rp) (cadr rp)) (list (car near-del) (cadr near-del)))
                              (* mark-r 6.5)))
                    (setq hit T)
                  )
                )
              )
            )
          )
        )

        ;; 3) PV_LABEL 图层分区概览框与逆变器汇总标牌文字：按 XDATA 或上方概览区命中
        (if (and (not hit) (= lyr "PV_LABEL"))
          (progn
            (if (and (= xd0 "AREA_NOTE") xd1 (member xd1 del-inv-names))
              (setq hit T)
            )
            (if (and (not hit)
                     (or (= xd0 "AREA_NOTE")
                         (wcmatch txt-val "光伏*,组件:*,容量:*,逆变器*")))
              (foreach rp ref-pts
                (if (and (not hit) (in-note-area-p rp)) (setq hit T))
              )
            )
          )
        )

        (if hit
          (if (entdel e) (setq cnt (1+ cnt)))
        )
        (setq i (1+ i))
      )
    )
  )
  cnt
)

;; 按汇流路径末端实际来向，计算逆变器圆周外缘接入端子点（杜绝汇流线穿进圆心压住编号！）
;; 返回局部坐标 (u v)，精确落在半径 inv-rad 的圆周来向侧，正极/负极分居两侧有序排开
(defun pv:calc-inv-rim-term (c-route inv-l inv-rad slot is-pos-p
                             / iu iv n prev du dv spread off chord)
  (setq iu (car inv-l)
        iv (cadr inv-l)
        n  (length c-route))
  (if (or (< n 2) (<= inv-rad 1e-3))
    inv-l
    (progn
      (setq prev   (nth (- n 2) c-route)
            du     (- iu (car prev))
            dv     (- iv (cadr prev))
            ;; 正极分布在一侧 [-0.76R, -0.10R]，负极分布在另一侧 [+0.10R, +0.76R]
            spread (if is-pos-p
                     (max (* -0.76 inv-rad) (min (* -0.10 inv-rad) (+ (* -0.42 inv-rad) (* slot (* 0.08 inv-rad)))))
                     (max (* 0.10 inv-rad)  (min (* 0.76 inv-rad)  (+ (* 0.42 inv-rad)  (* slot (* 0.08 inv-rad)))))))
      (setq chord (sqrt (max 0.0 (- (* inv-rad inv-rad) (* spread spread)))))
      (if (>= (abs dv) (abs du))
        ;; 竖向进线：从南来止于南圆周，从北来止于北圆周
        (list (+ iu spread) (if (>= dv 0.0) (- iv chord) (+ iv chord)))
        ;; 横向进线：从西来止于西圆周，从东来止于东圆周
        (list (if (>= du 0.0) (- iu chord) (+ iu chord)) (+ iv spread))
      )
    )
  )
)

;; 优选组串编号标注位置（防互压微调版）：寻找最长水平直段中点，结合已放置文字框自动微移错开，避免相邻标签互压
;; 返回: (list world-pt updated-placed-boxes)
(defun pv:find-best-label-pos-nonoverlap (smods ang mod-dx mod-min txt-h global-s-idx lbl-str placed-boxes
                                          / best-run cur-run prev it mid-it u v off hw hh
                                            cands chosen cand cu cv hit b bu bv bhw bhh)
  (setq best-run nil cur-run (list (car smods)) prev (car smods))
  (foreach it (cdr smods)
    (if (<= (abs (- (nth 4 it) (nth 4 prev))) (* 0.35 mod-min))
      (setq cur-run (cons it cur-run))
      (progn
        (if (> (length cur-run) (length best-run)) (setq best-run cur-run))
        (setq cur-run (list it))
      )
    )
    (setq prev it)
  )
  (if (> (length cur-run) (length best-run)) (setq best-run cur-run))
  (setq best-run (reverse best-run)
        mid-it   (nth (/ (length best-run) 2) best-run)
        u        (nth 3 mid-it)
        v        (nth 4 mid-it)
        off      (* txt-h (if (= (rem global-s-idx 2) 0) 0.85 -0.85))
        hw       (* 0.44 txt-h (max 6 (strlen lbl-str)))
        hh       (* 0.72 txt-h)
        cands    (list (list u (+ v off))
                       (list u (- v off))
                       (list u (+ v (* 1.65 off)))
                       (list u (- v (* 1.65 off)))
                       (list (+ u (* 1.15 mod-dx)) (+ v off))
                       (list (- u (* 1.15 mod-dx)) (+ v off)))
        chosen   nil)
  (foreach cand cands
    (if (null chosen)
      (progn
        (setq cu (car cand) cv (cadr cand) hit nil)
        (foreach b placed-boxes
          (setq bu (nth 0 b) bv (nth 1 b) bhw (nth 2 b) bhh (nth 3 b))
          (if (and (< (abs (- cu bu)) (+ hw bhw))
                   (< (abs (- cv bv)) (+ hh bhh)))
            (setq hit T)
          )
        )
        (if (not hit) (setq chosen cand))
      )
    )
  )
  (if (null chosen) (setq chosen (car cands)))
  (list (pv:l2w chosen ang)
        (cons (list (car chosen) (cadr chosen) hw hh) placed-boxes))
)

;; 保留兼容入口
(defun pv:find-best-label-pos (smods ang mod-min txt-h global-s-idx)
  (car (pv:find-best-label-pos-nonoverlap smods ang mod-min mod-min txt-h global-s-idx "STR-01 (18)" nil))
)

;; 逆变器直流接入说明智能排布（近邻成组自动合并为带边框遮罩汇总标牌，独立单台绘制紧凑双行遮罩短标）
;; inv-draw-items 元素格式: (list inv-name inv-kw grp-n inv-pt-w inv-l)
;; 返回: (list border-ents text-ents) 便于按层级统一置顶
(defun pv:draw-inv-callouts (inv-draw-items inv-rad txt-h ang mod-bb cable-area
                             / n visited clusters i queue cur grp j ci cj d thr
                               arr-u arr-v border-ents text-ents
                               cl sorted-cl u0 u1 v0 v1 cu cv span-u span-v
                               item nm kw gn il side-dir gap
                               line-h lines l-str full-str max-chars
                               bw bh x0 y0 pt-l pt-w p1 p2 p3 p4 xd-cab be te)
  (setq border-ents nil
        text-ents   nil
        n           (length inv-draw-items))
  (if (= n 0)
    (list nil nil)
    (progn
      (setq thr   (* 16.0 txt-h)
            arr-u (* 0.5 (+ (nth 0 mod-bb) (nth 1 mod-bb)))
            arr-v (* 0.5 (+ (nth 2 mod-bb) (nth 3 mod-bb)))
            visited nil
            clusters nil
            i 0)
      ;; 1. 连通分量聚类：中心距 < 16*txt-h 的近邻逆变器归入同一组
      (while (< i n)
        (if (not (member i visited))
          (progn
            (setq queue (list i) visited (cons i visited) grp nil)
            (while queue
              (setq cur   (car queue)
                    queue (cdr queue)
                    grp   (cons (nth cur inv-draw-items) grp)
                    ci    (nth 4 (nth cur inv-draw-items))
                    j     0)
              (while (< j n)
                (if (not (member j visited))
                  (progn
                    (setq cj (nth 4 (nth j inv-draw-items))
                          d  (sqrt (+ (* (- (car ci) (car cj)) (- (car ci) (car cj)))
                                      (* (- (cadr ci) (cadr cj)) (- (cadr ci) (cadr cj))))))
                    (if (< d thr)
                      (setq visited (cons j visited)
                            queue   (cons j queue))
                    )
                  )
                )
                (setq j (1+ j))
              )
            )
            (setq clusters (cons (reverse grp) clusters))
          )
        )
        (setq i (1+ i))
      )

      ;; 2. 逐组绘制说明：单台紧凑 2 行遮罩标；多台近邻自动合并为一张带边框与背景遮罩的汇总标牌
      (foreach cl (reverse clusters)
        (setq sorted-cl (pv:merge-sort cl '(lambda (a b) (pv:natural-lt (nth 0 a) (nth 0 b))))
              u0 1e30 u1 -1e30 v0 1e30 v1 -1e30)
        (foreach item sorted-cl
          (setq il (nth 4 item))
          (if (< (car il) u0) (setq u0 (car il)))
          (if (> (car il) u1) (setq u1 (car il)))
          (if (< (cadr il) v0) (setq v0 (cadr il)))
          (if (> (cadr il) v1) (setq v1 (cadr il)))
        )
        (setq cu     (* 0.5 (+ u0 u1))
              cv     (* 0.5 (+ v0 v1))
              span-u (- u1 u0)
              span-v (- v1 v0)
              gap    (* txt-h 1.15)
              xd-cab (list (cons 1000 "AREA_NOTE") (cons 1000 (nth 0 (car sorted-cl)))))

        (if (= (length sorted-cl) 1)
          ;; 独立单台逆变器：在远离方阵进线的北/南侧放置紧凑双行遮罩标
          (progn
            (setq item   (car sorted-cl)
                  nm     (nth 0 item)
                  gn     (nth 2 item)
                  il     (nth 4 item)
                  line-h (* txt-h 0.72)
                  full-str (strcat nm ": " (itoa gn) "串/" (itoa (* 2 gn)) "根\\PPV1-F 1x"
                                   (pv:fmt-kw cable-area) "mm2")
                  pt-l   (if (>= arr-v (cadr il))
                           (list (car il) (- (cadr il) inv-rad (* line-h 2.0)))
                           (list (car il) (+ (cadr il) inv-rad (* line-h 2.0))))
                  pt-w   (pv:l2w pt-l ang)
                  te     (pv:draw-mtext-masked pt-w full-str line-h ang "PV_LABEL" nil 5 xd-cab))
            (if te (setq text-ents (cons te text-ents)))
          )
          ;; 多台近邻逆变器：合并为一张清晰多行带边框遮罩汇总标牌，置于远离方阵进线一侧
          (progn
            (setq line-h   (* txt-h 0.76)
                  lines    (list (strcat "逆变器直流接入说明 (PV1-F 1x" (pv:fmt-kw cable-area) "mm2)"))
                  max-chars 26)
            (foreach item sorted-cl
              (setq nm    (nth 0 item)
                    kw    (nth 1 item)
                    gn    (nth 2 item)
                    l-str (strcat nm " (" (pv:fmt-kw kw) "kW): " (itoa gn) "串 / " (itoa (* 2 gn)) "根")
                    lines (cons l-str lines))
              (if (> (strlen l-str) max-chars) (setq max-chars (strlen l-str)))
            )
            (setq lines    (reverse lines)
                  full-str (car lines))
            (foreach l-str (cdr lines)
              (setq full-str (strcat full-str "\\P" l-str))
            )
            (setq bw (* line-h (+ 2.2 (* 0.72 max-chars)))
                  bh (* line-h (+ 1.4 (* 1.62 (length lines)))))
            ;; 选择远离方阵进线的一侧（竖排优先东/西外侧，横排/簇优先南/北外侧）
            (cond
              ((> span-v (* 1.25 (max span-u 1.0)))
               (if (>= arr-u cu)
                 (setq x0 (- u0 inv-rad gap bw) y0 (- cv (* 0.5 bh)))
                 (setq x0 (+ u1 inv-rad gap)    y0 (- cv (* 0.5 bh)))
               ))
              ((>= arr-v cv)
               (setq x0 (- cu (* 0.5 bw)) y0 (- v0 inv-rad gap bh)))
              (T
               (setq x0 (- cu (* 0.5 bw)) y0 (+ v1 inv-rad gap)))
            )
            (setq p1 (pv:l2w (list x0 y0) ang)
                  p2 (pv:l2w (list (+ x0 bw) y0) ang)
                  p3 (pv:l2w (list (+ x0 bw) (+ y0 bh)) ang)
                  p4 (pv:l2w (list x0 (+ y0 bh)) ang))
            (regapp "PVHELPER")
            (setq be
              (entmakex
                (list '(0 . "LWPOLYLINE")
                      '(100 . "AcDbEntity")
                      '(8 . "PV_LABEL")
                      '(62 . 40)
                      '(100 . "AcDbPolyline")
                      '(90 . 4)
                      '(70 . 1)
                      (cons 43 (* line-h 0.09))
                      (cons 10 p1)
                      (cons 10 p2)
                      (cons 10 p3)
                      (cons 10 p4)
                      (list -3 (cons "PVHELPER" xd-cab)))
              )
            )
            (if be (setq border-ents (cons be border-ents)))
            (setq pt-w (pv:l2w (list (+ x0 (* 0.5 bw)) (+ y0 (* 0.5 bh))) ang)
                  te   (pv:draw-mtext-masked pt-w full-str line-h ang "PV_LABEL" nil 5 xd-cab))
            (if te (setq text-ents (cons te text-ents)))
          )
        )
      )
      (list (reverse border-ents) (reverse text-ents))
    )
  )
)

;; 绘制本区精简装机概览标注框（原生带背景遮罩 MTEXT + 边框 + AREA_NOTE XDATA，返回 (list box-ent txt-ent)）
(defun pv:draw-area-overview-box (anchor-l ang txt-h wired-mods mod-wp str-cnt str-mode inv-cnt tot-ac-kw tag-inv-name
                                  / pt-w x0 y0 h pad box-w box-h l1 l2 l3 full-s kwp ratio-s xd-note be te)
  (regapp "PVHELPER")
  (setq pt-w    (pv:l2w anchor-l ang)
        x0      (car pt-w)
        y0      (cadr pt-w)
        h       (* txt-h 1.00)
        pad     (* h 0.75)
        kwp     (/ (* wired-mods mod-wp) 1000.0)
        ratio-s (if (> tot-ac-kw 1e-4) (rtos (/ kwp tot-ac-kw) 2 2) "-")
        l1      "光伏分区装机概览"
        l2      (strcat "组件: " (itoa wired-mods) "块 (" (rtos mod-wp 2 0) "Wp) | 组串: "
                        (itoa str-cnt) "串 (" str-mode "型)")
        l3      (strcat "容量: " (rtos kwp 2 2) " kWp | 逆变器: "
                        (itoa inv-cnt) "台 " (pv:fmt-kw tot-ac-kw) "kW (容配 " ratio-s ")")
        full-s  (strcat l1 "\\P" l2 "\\P" l3)
        box-w   (* h 30.0)
        box-h   (* h 5.6)
        xd-note (list (cons 1000 "AREA_NOTE")
                      (cons 1000 (if tag-inv-name tag-inv-name ""))))
  ;; 外框闭合多段线（带 XDATA）
  (setq be
    (entmakex
      (list '(0 . "LWPOLYLINE")
            '(100 . "AcDbEntity")
            '(8 . "PV_LABEL")
            '(62 . 3)
            '(100 . "AcDbPolyline")
            '(90 . 4)
            '(70 . 1)
            (cons 43 (* h 0.08))
            (cons 10 (list x0 y0))
            (cons 10 (list (+ x0 box-w) y0))
            (cons 10 (list (+ x0 box-w) (+ y0 box-h)))
            (cons 10 (list x0 (+ y0 box-h)))
            (list -3 (cons "PVHELPER" xd-note)))
    )
  )
  ;; 整段带背景遮罩 MTEXT，压在屋面建筑线/轴网上也清晰可读
  (setq te (pv:draw-mtext-masked (list (+ x0 pad) (+ y0 (- box-h (* h 0.65))))
                                 full-s (* h 0.92) 0.0 "PV_LABEL" 2 1 xd-note))
  (list be te)
)


;;; ============================================================================
;;; 逆变器就近归属分配 + 单串起串点(+)贴近所属逆变器优化
;;; ============================================================================

;; 校验候选走线指标 m1 是否不劣于基准 m2（绝不增加跨通道、跳接或折回，且正交线长不明显变长）
(defun pv:metric-not-worse-p (m1 m2)
  (and (<= (nth 0 m1) (nth 0 m2))
       (<= (nth 1 m1) (nth 1 m2))
       (<= (nth 2 m1) (nth 2 m2))
       (<= (nth 3 m1) (+ (nth 3 m2) 150.0)))
)

;; 计算组串几何质心到逆变器局部坐标的曼哈顿距离
(defun pv:string-centroid-dist (smods inv-l / su sv n m)
  (if (or (null smods) (null inv-l))
    1e30
    (progn
      (setq su 0.0 sv 0.0 n (length smods))
      (foreach m smods
        (setq su (+ su (nth 3 m))
              sv (+ sv (nth 4 m)))
      )
      (+ (abs (- (/ su n) (car inv-l)))
         (abs (- (/ sv n) (cadr inv-l))))
    )
  )
)

;; 极速保形多角起串朝向引擎：
;; - 单排/单列直线串（方案A）：保持相邻直连，O(1) 比选正/反两端，使起串点(+)落在离逆变器更近一端；
;; - 双排/多排紧凑块：在严格不劣化跨通道/跳接/折回指标(pv:metric-not-worse-p)的前提下，
;;   比选各角开口方向（如双排 U 块西开口 vs 东开口、多排/竖条四角），
;;   第一优先最小化双端汇流总距 dist(+,inv)+dist(-,inv)，第二优先强制起串点(+)落在距逆变器更近一端。
(defun pv:orient-string-toward-inv (smods inv-l mod-dx mod-dy
                                    / u0 u1 v0 v1 m u v p1 p2 d1 d2
                                      best-s best-tot best-d1 base-m
                                      s-rows s-cols try-rows-p try-cols-p
                                      c r-ord c-ord cand cm cp1 cp2 cd1 cd2 ctot try-cand)
  (defun try-cand (raw-c check-m-p / cc cp-a cp-b ca cb csum cm-v)
    (if (and raw-c (= (length raw-c) (length smods)))
      (progn
        ;; 1) 极性归一化：对同一串形，始终将距逆变器更近的一端设为起串点(+)
        (setq cp-a (car raw-c)
              cp-b (last raw-c)
              ca   (+ (abs (- (nth 3 cp-a) (car inv-l))) (abs (- (nth 4 cp-a) (cadr inv-l))))
              cb   (+ (abs (- (nth 3 cp-b) (car inv-l))) (abs (- (nth 4 cp-b) (cadr inv-l)))))
        (if (< (+ cb 10.0) ca)
          (setq cc (reverse raw-c) csum (+ ca cb) ca cb)
          (setq cc raw-c           csum (+ ca cb))
        )
        ;; 2) 仅当距离更优（双端总距更短，或总距持平时 + 端更近）时再校核走线指标，节省大量计算
        (if (or (< (+ csum 10.0) best-tot)
                (and (<= (abs (- csum best-tot)) 10.0) (< (+ ca 10.0) best-d1)))
          (progn
            (if check-m-p
              (setq cm-v (pv:string-wire-metrics cc mod-dx mod-dy))
              (setq cm-v base-m)
            )
            (if (or (not check-m-p) (pv:metric-not-worse-p cm-v base-m))
              (setq best-s   cc
                    best-tot csum
                    best-d1  ca)
            )
          )
        )
      )
    )
  )

  (if (or (null inv-l) (<= (length smods) 1))
    smods
    (progn
      ;; 先以当前串形的正/反方向作为基准（保证至少满足 + 端更近逆变器）
      (setq p1 (car smods)
            p2 (last smods)
            d1 (+ (abs (- (nth 3 p1) (car inv-l))) (abs (- (nth 4 p1) (cadr inv-l))))
            d2 (+ (abs (- (nth 3 p2) (car inv-l))) (abs (- (nth 4 p2) (cadr inv-l)))))
      (if (< (+ d2 10.0) d1)
        (setq best-s (reverse smods) best-tot (+ d1 d2) best-d1 d2)
        (setq best-s smods           best-tot (+ d1 d2) best-d1 d1)
      )

      ;; 统计本串 2D 跨度：单排或单列直接返回（方案A：保持相邻直连，O(1) 零多余开销）
      (setq u0 1e30 u1 -1e30 v0 1e30 v1 -1e30)
      (foreach m smods
        (setq u (nth 3 m) v (nth 4 m))
        (if (< u u0) (setq u0 u))
        (if (> u u1) (setq u1 u))
        (if (< v v0) (setq v0 v))
        (if (> v v1) (setq v1 v))
      )
      (if (and (> (- u1 u0) (* 0.45 mod-dx))
               (> (- v1 v0) (* 0.45 mod-dy)))
        (progn
          (setq base-m     (pv:string-wire-metrics best-s mod-dx mod-dy)
                s-rows     (pv:group-smods-axis smods (* 0.45 mod-dy) T)
                s-cols     (pv:group-smods-axis smods (* 0.45 mod-dx) nil)
                ;; 剪枝：若当前已是 0跨通道/0跳接 的紧凑块，跳过明显折回过多的另一轴方向
                try-rows-p (or (> (nth 0 base-m) 0) (> (nth 1 base-m) 0)
                               (<= (length s-rows) (+ (nth 2 base-m) 2)))
                try-cols-p (or (> (nth 0 base-m) 0) (> (nth 1 base-m) 0)
                               (<= (length s-cols) (+ (nth 2 base-m) 2))))
          (if try-rows-p
            (foreach c '("NW" "NE" "SW" "SE")
              (setq r-ord (if (or (= c "SW") (= c "SE")) (reverse s-rows) s-rows)
                    cand  (pv:stitch-groups-nearest r-ord (or (= c "NE") (= c "SE"))))
              (try-cand cand T)
            )
          )
          (if try-cols-p
            (foreach c '("NW" "NE" "SW" "SE")
              (setq c-ord (if (or (= c "NE") (= c "SE")) (reverse s-cols) s-cols)
                    cand  (pv:stitch-groups-nearest c-ord (or (= c "SW") (= c "SE"))))
              (try-cand cand T)
            )
          )
        )
      )
      best-s
    )
  )
)

;; 多台逆变器按点选位置空间就近归属各组串（严格保持每台逆变器的计划串数与额定功率不变）
;; 算法: 最大遗憾值贪心分配 + 2-opt 成对交换优化，消除跨区交叉汇流线
(defun pv:assign-strings-by-inv-proximity (all-strs inv-plan inv-pts ang
                                           / n-str n-inv inv-ls centroids s su sv m
                                             dist-mat i k row-d rem-caps unassigned assign-vec
                                             best-si best-k best-reg si d1 d2 k1 d
                                             improved pass a b ia ib da-a db-b da-b db-a
                                             groups g-idxs g-strs inv-l-cur)
  (setq n-str (length all-strs)
        n-inv (length inv-plan))
  (if (or (<= n-inv 1) (null inv-pts) (/= (length inv-pts) n-inv) (= n-str 0))
    (pv:slice-strings-by-plan all-strs inv-plan)
    (progn
      (setq inv-ls (mapcar '(lambda (p) (pv:w2l p ang)) inv-pts))
      ;; 计算每条组串几何质心（局部坐标）
      (setq centroids nil)
      (foreach s all-strs
        (setq su 0.0 sv 0.0)
        (foreach m s
          (setq su (+ su (nth 3 m)) sv (+ sv (nth 4 m)))
        )
        (setq centroids (cons (list (/ su (length s)) (/ sv (length s))) centroids))
      )
      (setq centroids (reverse centroids))

      ;; 构建 n-str x n-inv 曼哈顿距离矩阵
      (setq dist-mat nil i 0)
      (while (< i n-str)
        (setq row-d nil k 0)
        (while (< k n-inv)
          (setq row-d (cons (+ (abs (- (car (nth i centroids)) (car (nth k inv-ls))))
                               (abs (- (cadr (nth i centroids)) (cadr (nth k inv-ls)))))
                            row-d)
                k (1+ k))
        )
        (setq dist-mat (cons (reverse row-d) dist-mat)
              i (1+ i))
      )
      (setq dist-mat (reverse dist-mat))

      ;; 阶段 1: 最大遗憾值贪心分配（优先锁定距最近与次近逆变器差值最大的组串）
      (setq rem-caps   (mapcar '(lambda (p) (nth 2 p)) inv-plan)
            unassigned nil
            assign-vec nil
            i 0)
      (while (< i n-str)
        (setq unassigned (cons i unassigned)
              assign-vec (cons 0 assign-vec)
              i (1+ i))
      )
      (setq unassigned (reverse unassigned))

      (while unassigned
        (setq best-si nil best-k 0 best-reg -1.0)
        (foreach si unassigned
          (setq d1 1e30 d2 1e30 k1 0 k 0)
          (while (< k n-inv)
            (if (> (nth k rem-caps) 0)
              (progn
                (setq d (nth k (nth si dist-mat)))
                (cond
                  ((< d d1) (setq d2 d1 d1 d k1 k))
                  ((< d d2) (setq d2 d))
                )
              )
            )
            (setq k (1+ k))
          )
          (if (> (- d2 d1) best-reg)
            (setq best-reg (- d2 d1) best-si si best-k k1)
          )
        )
        (setq assign-vec (pv:replace-nth assign-vec best-si best-k)
              rem-caps   (pv:replace-nth rem-caps best-k (1- (nth best-k rem-caps))))
        ;; 使用 C 级 vl-remove 极速移除 best-si
        (setq unassigned (vl-remove best-si unassigned))
      )

      ;; 阶段 2: 2-opt 成对交换优化（保持每台逆变器串数严格不变，彻底消除交叉连线）
      (setq improved T pass 0)
      (while (and improved (< pass 6))
        (setq improved nil pass (1+ pass) ia 0)
        (while (< ia n-str)
          (setq a (nth ia assign-vec) ib (1+ ia))
          (while (< ib n-str)
            (setq b (nth ib assign-vec))
            (if (/= a b)
              (progn
                (setq da-a (nth a (nth ia dist-mat))
                      db-b (nth b (nth ib dist-mat))
                      da-b (nth b (nth ia dist-mat))
                      db-a (nth a (nth ib dist-mat)))
                (if (< (+ da-b db-a 10.0) (+ da-a db-b))
                  (setq assign-vec (pv:replace-nth assign-vec ia b)
                        assign-vec (pv:replace-nth assign-vec ib a)
                        a b
                        improved T)
                )
              )
            )
            (setq ib (1+ ib))
          )
          (setq ia (1+ ia))
        )
      )

      ;; 组装各台逆变器的组串分组，并在每台内部按距逆变器由近到远规整排序
      (setq groups nil k 0)
      (while (< k n-inv)
        (setq g-idxs nil i 0)
        (while (< i n-str)
          (if (= (nth i assign-vec) k) (setq g-idxs (cons i g-idxs)))
          (setq i (1+ i))
        )
        (setq g-idxs (pv:merge-sort g-idxs
                       '(lambda (p q) (< (nth k (nth p dist-mat)) (nth k (nth q dist-mat)))))
              g-strs (mapcar '(lambda (idx) (nth idx all-strs)) g-idxs)
              groups (cons g-strs groups)
              k (1+ k))
      )
      (reverse groups)
    )
  )
)

;; 跨逆变器不同串长时的空间片区就近切分：按各台逆变器安装点在屋面主轴上的投影顺序重排片区并重新成串
;; 若全部组串块数一致则自动退回常规 2-opt 就近归属；返回 (list final-all-strs final-inv-groups)
(defun pv:assign-strings-spatially-smart (rows mod-dx mod-dy all-strs inv-plan inv-pts ang str-mode chosen-corner
                                          / n-inv has-diff l0 s base-groups per-inv-sizes
                                            p-first p-last du dv inv-ls idx-projs k il proj
                                            ordered-idxs ord-sizes res-new new-strs rem-s
                                            groups-vec sc grp g-sorted)
  (setq n-inv    (length inv-plan)
        has-diff nil)
  (if (and all-strs (> (length all-strs) 1))
    (progn
      (setq l0 (length (car all-strs)))
      (foreach s (cdr all-strs)
        (if (/= (length s) l0) (setq has-diff T))
      )
    )
  )
  (if (or (not has-diff) (<= n-inv 1) (null inv-pts) (/= (length inv-pts) n-inv))
    (list all-strs (pv:assign-strings-by-inv-proximity all-strs inv-plan inv-pts ang))
    (progn
      ;; 1. 提取每台逆变器当前的串长序列
      (setq base-groups   (pv:slice-strings-by-plan all-strs inv-plan)
            per-inv-sizes (mapcar '(lambda (g) (mapcar 'length g)) base-groups)
            p-first       (car (car all-strs))
            p-last        (last (last all-strs))
            du            (- (nth 3 p-last) (nth 3 p-first))
            dv            (- (nth 4 p-last) (nth 4 p-first))
            inv-ls        (mapcar '(lambda (p) (pv:w2l p ang)) inv-pts)
            idx-projs     nil
            k             0)
      (if (< (+ (abs du) (abs dv)) 1e-3) (setq du 1.0 dv 0.0))
      (while (< k n-inv)
        (setq il   (nth k inv-ls)
              proj (+ (* (car il) du) (* (cadr il) dv))
              idx-projs (cons (cons k proj) idx-projs)
              k    (1+ k))
      )
      ;; 2. 按逆变器沿屋面走线方向由近到远排序，依次拼出空间有序串长表
      (setq ordered-idxs (mapcar 'car (pv:merge-sort idx-projs '(lambda (a b) (< (cdr a) (cdr b)))))
            ord-sizes    nil)
      (foreach k ordered-idxs
        (foreach s (nth k per-inv-sizes)
          (setq ord-sizes (cons s ord-sizes))
        )
      )
      (setq ord-sizes (reverse ord-sizes)
            res-new   (pv:resolve-strings-by-sizes rows mod-dx mod-dy ord-sizes str-mode chosen-corner)
            new-strs  (nth 0 res-new)
            rem-s     new-strs
            groups-vec nil
            k         0)
      (while (< k n-inv)
        (setq groups-vec (cons nil groups-vec) k (1+ k))
      )
      ;; 3. 按空间顺序切分并放回原逆变器槽位，同时按距本台逆变器由近到远整理
      (foreach k ordered-idxs
        (setq sc (length (nth k per-inv-sizes))
              grp nil)
        (while (and (> sc 0) rem-s)
          (setq grp (cons (car rem-s) grp)
                rem-s (cdr rem-s)
                sc (1- sc))
        )
        (setq il (nth k inv-ls)
              g-sorted (pv:merge-sort (reverse grp)
                         '(lambda (s1 s2)
                            (< (pv:string-centroid-dist s1 il)
                               (pv:string-centroid-dist s2 il))))
              groups-vec (pv:replace-nth groups-vec k g-sorted))
      )
      (list new-strs groups-vec)
    )
  )
)


;;; ============================================================================
;;; 直流电缆工程算量引擎：扣除组件自带线有效长度 + 空间返线余量 + 最小下料
;;; ============================================================================

;; 计算单串内真实需要额外采购的补线/跨排/跨支架跳线长度
;; 返回: (list total-jumper-m jumper-count)
(defun pv:calc-string-jumper-len (smods mod-dx mod-dy pos-mm neg-mm bend-mm
                                  adj-row-m cross-add-m min-jump-m
                                  / portrait-p eff-reach-mm short-inset-mm
                                    tot-m j-cnt prev cur du dv gx gy
                                    same-row-p same-col-p is-cross-p
                                    jb-plan-mm spatial-mm need-m)
  (setq portrait-p     (>= mod-dy mod-dx)
        eff-reach-mm   (max 0.0 (- (+ pos-mm neg-mm) bend-mm))
        short-inset-mm (max 0.0 (- (min mod-dx mod-dy) 300.0))
        tot-m          0.0
        j-cnt          0)
  (if (and smods (> (length smods) 1))
    (progn
      (setq prev (car smods))
      (foreach cur (cdr smods)
        (setq du         (abs (- (nth 3 cur) (nth 3 prev)))
              dv         (abs (- (nth 4 cur) (nth 4 prev)))
              gx         (max 0.0 (- du mod-dx))
              gy         (max 0.0 (- dv mod-dy))
              same-row-p (<= dv (* 0.45 mod-dy))
              same-col-p (<= du (* 0.45 mod-dx))
              is-cross-p (or (> gx 200.0) (> gy 200.0)))
        ;; 1) 基于三分体接线盒位置计算两块组件接线盒间正交平面走线距离 (mm)
        (cond
          (portrait-p
           ;; 竖装: 长边在左右(U轴跨长边), 短边在上下(V轴跨短边)
           (cond
             (same-row-p (setq jb-plan-mm (+ gx 300.0)))
             (same-col-p (setq jb-plan-mm dv))
             (T          (setq jb-plan-mm (max (+ gx 300.0) (- (+ du dv) short-inset-mm))))
           )
          )
          (T
           ;; 横装: 长边在上下(V轴跨长边), 短边在左右(U轴跨短边)
           (cond
             (same-row-p (setq jb-plan-mm du))
             (same-col-p (setq jb-plan-mm (+ gy 300.0)))
             (T          (setq jb-plan-mm (max (+ gy 300.0) (- (+ du dv) short-inset-mm))))
           )
          )
        )
        ;; 2) 自带线不足以直接搭接时，计入空间返线余量、扣除自带线有效长度，且不低于单根最小下料
        (if (> jb-plan-mm (+ eff-reach-mm 1e-4))
          (progn
            (setq spatial-mm
              (cond
                (is-cross-p (* cross-add-m 1000.0))  ; 跨通道/跨支架/跨檩条穿管返线
                (same-row-p 200.0)                   ; 同排紧邻补线(如横装短线)沿导轨绑扎余量
                (T          (* adj-row-m 1000.0))    ; 同支架紧邻换排背面下翻绑扎余量
              )
            )
            (setq need-m (/ (- (+ jb-plan-mm spatial-mm) eff-reach-mm) 1000.0))
            (if (< need-m min-jump-m) (setq need-m min-jump-m))
            (setq tot-m (+ tot-m need-m)
                  j-cnt (1+ j-cnt))
          )
        )
        (setq prev cur)
      )
    )
  )
  (list tot-m j-cnt)
)

;; 汇总多串的串内跳线总长与跳线处数（供面板实时预估）
(defun pv:calc-all-strings-jumpers (all-strs mod-dx mod-dy pos-mm neg-mm bend-mm
                                    adj-row-m cross-add-m min-jump-m
                                    / tot-m tot-c sm res)
  (setq tot-m 0.0 tot-c 0)
  (foreach sm all-strs
    (setq res   (pv:calc-string-jumper-len sm mod-dx mod-dy pos-mm neg-mm bend-mm
                                           adj-row-m cross-add-m min-jump-m)
          tot-m (+ tot-m (car res))
          tot-c (+ tot-c (cadr res)))
  )
  (list tot-m tot-c)
)


;;; ============================================================================
;;; 面板可调尺寸辅助 + 直流电缆算量/压降/桥架详细计算书引擎 (预览 / TXT文档 / CAD表格)
;;; ============================================================================

;; 根据当前窗口尺寸档位 ("S"/"M"/"L") 返回对应的 DCL 对话框名
(defun pv:dlg-name-for-size (base-name sz)
  (cond
    ((= sz "S") (strcat base-name "_s"))
    ((= sz "L") (strcat base-name "_l"))
    (T          base-name)
  )
)

;; 窗口尺寸步进调整 ("S" <-> "M" <-> "L")
(defun pv:size-step (cur-sz delta / idx)
  (setq idx (cond ((= cur-sz "S") 0) ((= cur-sz "L") 2) (T 1)))
  (setq idx (max 0 (min 2 (+ idx delta))))
  (nth idx '("S" "M" "L"))
)

;; 统一构建直流电缆算量、压降校核与桥架选型详细计算书数据
;; 参数:
;;   mode          - "TRIAL"(布逆变器前试算预览) 或 "ACTUAL"(读取图面实测路径)
;;   items         - ((sid mod-cnt jump-cnt jump-m lead-pos-m lead-neg-m) ...)
;;   params        - (cpos cneg cbend minj adj crs edrop cab-k area temp vmp imp pn-gap bnd-gap ref-dist)
;;   max-cables-in - 实测主通道最大并发电缆根数 (nil 或 <=0 时按总串数 x 2 估算)
;;   ascii-p       - T=纯 ASCII 国际工程文档(避免 Mac write-line \U+ 转义), nil=中文面板/CAD表格
;; 返回: (list detail-lines tbl-rows meta-list)
(defun pv:build-calc-sheet (mode items params max-cables-in ascii-p
                            / cpos cneg cbend minj adj crs edrop cab-k area temp vmp imp pn-gap bnd-gap ref-dist
                              eff-reach ded-pos ded-neg rho
                              lines tbl-rows idx it r sid mc jc jm lp ln loop-m buy-m u-str dv-v dv-pct loss-w ok-p
                              tot-mods tot-jc tot-jm tot-lp tot-ln tot-loop tot-buy tot-loss max-vd over-cnt
                              worst-it w-sid w-mc w-jm w-lp w-ln w-loop w-ustr w-dvv w-dvp w-lossw w-v6
                              max-cabs cab-od req-area tray-info tray-str fill-pct)
  (setq cpos     (nth 0 params)
        cneg     (nth 1 params)
        cbend    (nth 2 params)
        minj     (nth 3 params)
        adj      (nth 4 params)
        crs      (nth 5 params)
        edrop    (nth 6 params)
        cab-k    (nth 7 params)
        area     (nth 8 params)
        temp     (nth 9 params)
        vmp      (nth 10 params)
        imp      (nth 11 params)
        pn-gap   (nth 12 params)
        bnd-gap  (nth 13 params)
        ref-dist (nth 14 params)
        eff-reach (max 0.0 (- (+ cpos cneg) cbend))
        ded-pos   (max 0.0 (- cpos (* 0.5 cbend)))
        ded-neg   (max 0.0 (- cneg (* 0.5 cbend)))
        rho       (pv:rho-at-temp temp)
        tot-mods 0 tot-jc 0 tot-jm 0.0 tot-lp 0.0 tot-ln 0.0 tot-loop 0.0 tot-buy 0.0 tot-loss 0.0
        max-vd -1.0 over-cnt 0 worst-it nil
        tbl-rows nil idx 1)

  ;; 逐串演算并记录最不利组串
  (foreach it items
    (setq sid    (nth 0 it)
          mc     (nth 1 it)
          jc     (nth 2 it)
          jm     (nth 3 it)
          lp     (nth 4 it)
          ln     (nth 5 it)
          loop-m (+ jm lp ln)
          buy-m  (* loop-m cab-k)
          u-str  (* (max 1 mc) vmp)
          dv-v   (if (> area 1e-3) (/ (* imp rho loop-m) area) 0.0)
          dv-pct (if (> u-str 1e-3) (* 100.0 (/ dv-v u-str)) 0.0)
          loss-w (if (> area 1e-3) (/ (* imp imp rho loop-m) area) 0.0)
          ok-p   (<= dv-pct 1.50))
    (setq tot-mods (+ tot-mods mc)
          tot-jc   (+ tot-jc jc)
          tot-jm   (+ tot-jm jm)
          tot-lp   (+ tot-lp lp)
          tot-ln   (+ tot-ln ln)
          tot-loop (+ tot-loop loop-m)
          tot-buy  (+ tot-buy buy-m)
          tot-loss (+ tot-loss loss-w))
    (if (> dv-pct 1.50) (setq over-cnt (1+ over-cnt)))
    (if (> dv-pct max-vd)
      (setq max-vd   dv-pct
            worst-it (list sid mc jm lp ln loop-m u-str dv-v dv-pct loss-w))
    )
    (setq tbl-rows
      (cons (list (itoa idx) sid (itoa mc) (rtos jm 2 1) (rtos lp 2 1) (rtos ln 2 1)
                  (rtos loop-m 2 1) (rtos buy-m 2 1) (rtos dv-pct 2 2) (rtos loss-w 2 1)
                  (if ok-p (if ascii-p "OK" "合格") (if ascii-p "OVER!" "超标!"))
                  (rtos u-str 2 1) (rtos dv-v 2 2))
            tbl-rows)
          idx (1+ idx))
  )
  (setq tbl-rows (reverse tbl-rows))
  (if (< max-vd 0.0) (setq max-vd 0.0))

  ;; 桥架/线槽规格选型核算
  (setq max-cabs  (if (and max-cables-in (> max-cables-in 0)) max-cables-in (max 2 (* 2 (length items))))
        cab-od    (cond ((<= area 4.1) 30.2) ((<= area 6.1) 38.5) (T 52.8))
        req-area  (/ (* max-cabs cab-od) 0.40)
        tray-info (pv:recommend-tray-size max-cabs area)
        tray-str  (car tray-info)
        fill-pct  (cadr tray-info))

  ;; 组织详细计算书文本行
  (if ascii-p
    ;; ---------- 纯 ASCII 国际工程计算书 (.txt 导出，Mac/Win 零乱码) ----------
    (progn
      (setq lines
        (list
          "=========================================================================================="
          "   PV DC CABLE SIZING, VOLTAGE DROP & CABLE TRAY CALCULATION REPORT (PVDesignHelper)"
          "=========================================================================================="
          (strcat "Mode         : " (if (= mode "ACTUAL") "ACTUAL (Measured from CAD Polylines)" (strcat "TRIAL PREVIEW (Ref 1-way Dist = " (rtos ref-dist 2 1) " m)")))
          (strcat "Strings/Mods : " (itoa (length items)) " Strings (" (itoa (* 2 (length items))) " DC Cables) | " (itoa tot-mods) " Modules")
          ""
          "[1. DESIGN PARAMETERS]"
          (strcat "  Built-in Leads     : L+ = " (rtos cpos 2 0) " mm, L- = " (rtos cneg 2 0) " mm, Bend/MC4 Loss = " (rtos cbend 2 0) " mm")
          (strcat "  Effective Reach    : L_eff = max(0, L+ + L- - Loss) = " (rtos eff-reach 2 0) " mm (Single pole: +" (rtos ded-pos 2 0) "/-" (rtos ded-neg 2 0) " mm)")
          (strcat "  Jumper Allowances  : AdjRow = " (rtos adj 2 2) " m, CrossAisle = " (rtos crs 2 2) " m, MinJumper = " (rtos minj 2 2) " m")
          (strcat "  Lead-out & Margin  : EndDrop = " (rtos edrop 2 2) " m/pole, Margin Factor K = " (rtos cab-k 2 2))
          (strcat "  Electrical Params  : Cable PV1-F 1x" (pv:fmt-kw area) " mm2, Temp T = " (rtos temp 2 1) " C, rho_T = " (rtos rho 2 5) " Ohm*mm2/m")
          (strcat "  Module MPP Spec    : Vmp = " (rtos vmp 2 2) " V, Imp = " (rtos imp 2 2) " A | PN Gap = " (rtos pn-gap 2 0) " mm, Bundle Gap = " (rtos bnd-gap 2 0) " mm")
          ""
          "[2. CORE ENGINEERING FORMULAS]"
          "  (1) Built-in Reach : L_eff = max(0, L+ + L- - L_loss)"
          "  (2) String Jumper  : L_jump,i = 0 (if D_jb <= L_eff), else max(L_min, (D_jb - L_eff)/1000 + H_spatial)"
          "  (3) Dual Lead-out  : L_pos = max(0, L_plan+ - L+_eff/1000) + H_end ; L_neg = max(0, L_plan- - L-_eff/1000) + H_end"
          "  (4) Procurement    : L_loop = L_jump + L_pos + L_neg ;  L_buy = L_loop * K_margin"
          "  (5) DC Resistivity : rho_T = 0.01724 * [1 + 0.00393 * (T - 20)]"
          "  (6) Voltage Drop   : dU = Imp * rho_T * L_loop / S (V) ;  dU% = dU / (N_mod * Vmp) * 100%  [Limit <= 1.50%]"
          "  (7) Peak DC Loss   : dP = Imp^2 * rho_T * L_loop / S (W)"
          "  (8) Tray Selection : A_req = (n_max * A_cab) / 0.40 ;  Fill% = (n_max * A_cab) / (W * H) * 100% <= 40%"
          ""
          "[3. PER-STRING CALCULATION TABLE]"
          "No | String_ID    | Mod | Jump(m) | Lead+(m)| Lead-(m)| Loop(m) | Buy(m)  | dU(%) | Loss(W)| Check"
          "---+--------------+-----+---------+---------+---------+---------+---------+-------+--------+------"
        )
      )
      (foreach r tbl-rows
        (setq lines
          (append lines
            (list
              (strcat (pv:pad-left (nth 0 r) 2) " | "
                      (pv:pad-right (nth 1 r) 12) " | "
                      (pv:pad-left (nth 2 r) 3) " | "
                      (pv:pad-left (nth 3 r) 7) " | "
                      (pv:pad-left (nth 4 r) 7) " | "
                      (pv:pad-left (nth 5 r) 7) " | "
                      (pv:pad-left (nth 6 r) 7) " | "
                      (pv:pad-left (nth 7 r) 7) " | "
                      (pv:pad-left (nth 8 r) 5) " | "
                      (pv:pad-left (nth 9 r) 6) " | "
                      (nth 10 r))
            )
          )
        )
      )
      (setq lines
        (append lines
          (list
            "---+--------------+-----+---------+---------+---------+---------+---------+-------+--------+------"
            (strcat "TOT| " (pv:pad-right (strcat (itoa (length items)) " Strings") 12) " | "
                    (pv:pad-left (itoa tot-mods) 3) " | "
                    (pv:pad-left (rtos tot-jm 2 1) 7) " | "
                    (pv:pad-left (rtos tot-lp 2 1) 7) " | "
                    (pv:pad-left (rtos tot-ln 2 1) 7) " | "
                    (pv:pad-left (rtos tot-loop 2 1) 7) " | "
                    (pv:pad-left (rtos tot-buy 2 1) 7) " | "
                    (pv:pad-left (rtos max-vd 2 2) 5) " | "
                    (pv:pad-left (rtos tot-loss 2 1) 6) " | "
                    (if (= over-cnt 0) "ALL OK" (strcat (itoa over-cnt) " OVER")))
            ""
            "[4. WORST-CASE STRING STEP-BY-STEP VERIFICATION]"
          )
        )
      )
      (if worst-it
        (progn
          (setq w-sid (nth 0 worst-it) w-mc (nth 1 worst-it) w-jm (nth 2 worst-it)
                w-lp (nth 3 worst-it) w-ln (nth 4 worst-it) w-loop (nth 5 worst-it)
                w-ustr (nth 6 worst-it) w-dvv (nth 7 worst-it) w-dvp (nth 8 worst-it)
                w-lossw (nth 9 worst-it)
                w-v6 (if (> w-ustr 1e-3) (* 100.0 (/ (* imp rho w-loop) (* 6.0 w-ustr))) 0.0))
          (setq lines
            (append lines
              (list
                (strcat "  Worst String : " w-sid " (" (itoa w-mc) " modules)")
                (strcat "  Step A (Vmp) : U_str = " (itoa w-mc) " x " (rtos vmp 2 2) " = " (rtos w-ustr 2 1) " V")
                (strcat "  Step B (Len) : L_loop = " (rtos w-jm 2 1) " + " (rtos w-lp 2 1) " + " (rtos w-ln 2 1) " = " (rtos w-loop 2 1) " m ;  L_buy = " (rtos (* w-loop cab-k) 2 1) " m")
                (strcat "  Step C (dU)  : dU = " (rtos imp 2 2) " x " (rtos rho 2 5) " x " (rtos w-loop 2 1) " / " (pv:fmt-kw area) " = " (rtos w-dvv 2 2) " V")
                (strcat "  Step D (dU%) : dU% = " (rtos w-dvv 2 2) " / " (rtos w-ustr 2 1) " x 100% = " (rtos w-dvp 2 2) "%  -> " (if (<= w-dvp 1.50) "PASS (<= 1.50%)" (strcat "FAIL (> 1.50%, upgrade to 6mm2 => " (rtos w-v6 2 2) "%)")))
                (strcat "  Step E (Loss): dP = " (rtos imp 2 2) "^2 x " (rtos rho 2 5) " x " (rtos w-loop 2 1) " / " (pv:fmt-kw area) " = " (rtos w-lossw 2 1) " W")
              )
            )
          )
        )
      )
      (setq lines
        (append lines
          (list
            ""
            "[5. CABLE TRAY / CONDUIT SELECTION (FILL <= 40%)]"
            (strcat "  Max Concurrent Cables : n_max = " (itoa max-cabs) " pcs (PV1-F 1x" (pv:fmt-kw area) " mm2, A_cab = " (rtos cab-od 2 1) " mm2)")
            (strcat "  Min Required Section  : A_req = " (itoa max-cabs) " x " (rtos cab-od 2 1) " / 0.40 = " (rtos req-area 2 0) " mm2")
            (strcat "  Recommended Tray Size : " tray-str " mm (Actual Fill Ratio = " (rtos fill-pct 2 1) "% <= 40%)")
            ""
            "[6. CONCLUSION]"
            (strcat "  Total DC Cable Procurement (PV1-F 1x" (pv:fmt-kw area) " mm2, K=" (rtos cab-k 2 2) "): " (rtos tot-buy 2 1) " m")
            (strcat "  Max Voltage Drop: " (rtos max-vd 2 2) "% | Total Peak DC Loss: " (rtos tot-loss 2 1) " W | Exceeded (>1.5%): " (itoa over-cnt) " strings")
            "=========================================================================================="
          )
        )
      )
    )
    ;; ---------- 中文详细计算书（供 DCL 子面板滚动查看 & CAD 计算书表格） ----------
    (progn
      (setq lines
        (list
          "======================== 光伏直流电缆算量、压降校核与桥架选型计算书 ========================"
          (strcat "计算模式: " (if (= mode "ACTUAL") "实测图纸模式 (按图上实际沿通道绘制的正/负极路径)" (strcat "布逆变器前试算预览 (参考单程距 = " (rtos ref-dist 2 1) " m)")))
          (strcat "统计范围: 共 " (itoa (length items)) " 串 (" (itoa (* 2 (length items))) " 根直流电缆) | 组件合计 " (itoa tot-mods) " 块")
          ""
          "【一、输入参数汇总】"
          (strcat "  1) 组件自带线: 正极 L+ = " (rtos cpos 2 0) "mm, 负极 L- = " (rtos cneg 2 0) "mm, 接头弯折损耗 = " (rtos cbend 2 0) "mm")
          (strcat "     -> 对插有效搭接 L_eff = " (rtos eff-reach 2 0) "mm | 单端有效扣减: +" (rtos ded-pos 2 0) "mm / -" (rtos ded-neg 2 0) "mm")
          (strcat "  2) 空间余量  : 紧邻换排 " (rtos adj 2 2) "m | 跨通道/支架 " (rtos crs 2 2) "m | 最小跳线 " (rtos minj 2 2) "m | 端头返线 " (rtos edrop 2 2) "m/极")
          (strcat "  3) 电气与排线: PV1-F 1x" (pv:fmt-kw area) "mm2 | 温度 T=" (rtos temp 2 1) "℃ (ρ_T=" (rtos rho 2 5) " Ω·mm2/m) | 采购系数 K=" (rtos cab-k 2 2))
          (strcat "     -> 组件 Vmp=" (rtos vmp 2 2) "V, Imp=" (rtos imp 2 2) "A | 正负贴邻距 " (rtos pn-gap 2 0) "mm | 线束间距 " (rtos bnd-gap 2 0) "mm")
          ""
          "【二、工程计算公式】"
          "  (1) 自带线有效搭接: L_eff = max(0, L+ + L- - L_损)"
          "  (2) 串内跳线净长  : D_jb <= L_eff 时为 0; 否则 L_跳 = max(L_min, (D_jb - L_eff)/1000 + H_空间)"
          "  (3) 首尾双极引出  : L_引+ = max(0, L_平面+ - L+_eff/1000) + H_端头 ; L_引- = max(0, L_平面- - L-_eff/1000) + H_端头"
          "  (4) 回路与采购总长: L_回路 = L_串内跳线 + L_引+ + L_引- ;  L_采购 = L_回路 x K_余量"
          "  (5) 铜导体电阻率  : ρ_T = 0.01724 x [1 + 0.00393 x (T - 20)]"
          "  (6) 直流压降与线损: ΔU = Imp·ρ_T·L_回路 / S ; ΔU% = ΔU / (N·Vmp) x 100% (限值 <=1.5%); ΔP = Imp^2·ρ_T·L_回路 / S"
          "  (7) 桥架选型(40%) : A_req = n_max x A_cab / 0.40 ; 填充率 η = n_max x A_cab / (W x H) <= 40%"
          ""
          "【三、逐串演算明细】"
          "序号| 组串编号    |块数| 跳线(m)| +引出(m)| -引出(m)| 回路(m)| 采购(m)| 压降(%)| 线损(W)| 校核"
          "----+-------------+----+--------+---------+---------+--------+--------+--------+--------+------"
        )
      )
      (foreach r tbl-rows
        (setq lines
          (append lines
            (list
              (strcat (pv:pad-left (nth 0 r) 3) " | "
                      (pv:pad-right (nth 1 r) 11) " | "
                      (pv:pad-left (nth 2 r) 2) " | "
                      (pv:pad-left (nth 3 r) 6) " | "
                      (pv:pad-left (nth 4 r) 7) " | "
                      (pv:pad-left (nth 5 r) 7) " | "
                      (pv:pad-left (nth 6 r) 6) " | "
                      (pv:pad-left (nth 7 r) 6) " | "
                      (pv:pad-left (nth 8 r) 6) " | "
                      (pv:pad-left (nth 9 r) 6) " | "
                      (nth 10 r))
            )
          )
        )
      )
      (setq lines
        (append lines
          (list
            "----+-------------+----+--------+---------+---------+--------+--------+--------+--------+------"
            (strcat "合计| " (pv:pad-right (strcat (itoa (length items)) "串") 11) " |"
                    (pv:pad-left (itoa tot-mods) 4) "| "
                    (pv:pad-left (rtos tot-jm 2 1) 6) " | "
                    (pv:pad-left (rtos tot-lp 2 1) 7) " | "
                    (pv:pad-left (rtos tot-ln 2 1) 7) " | "
                    (pv:pad-left (rtos tot-loop 2 1) 6) " | "
                    (pv:pad-left (rtos tot-buy 2 1) 6) " | "
                    (pv:pad-left (rtos max-vd 2 2) 6) " | "
                    (pv:pad-left (rtos tot-loss 2 1) 6) " | "
                    (if (= over-cnt 0) "全合格" (strcat (itoa over-cnt) "串超")))
            ""
            "【四、最不利组串带入数值逐步验算】"
          )
        )
      )
      (if worst-it
        (progn
          (setq w-sid (nth 0 worst-it) w-mc (nth 1 worst-it) w-jm (nth 2 worst-it)
                w-lp (nth 3 worst-it) w-ln (nth 4 worst-it) w-loop (nth 5 worst-it)
                w-ustr (nth 6 worst-it) w-dvv (nth 7 worst-it) w-dvp (nth 8 worst-it)
                w-lossw (nth 9 worst-it)
                w-v6 (if (> w-ustr 1e-3) (* 100.0 (/ (* imp rho w-loop) (* 6.0 w-ustr))) 0.0))
          (setq lines
            (append lines
              (list
                (strcat "  最不利组串: " w-sid " (" (itoa w-mc) " 块组件)")
                (strcat "  ① 工作电压: U_str = " (itoa w-mc) " x " (rtos vmp 2 2) " = " (rtos w-ustr 2 1) " V")
                (strcat "  ② 回路长度: L_回路 = " (rtos w-jm 2 1) " + " (rtos w-lp 2 1) " + " (rtos w-ln 2 1) " = " (rtos w-loop 2 1) " m ; 采购长 = " (rtos (* w-loop cab-k) 2 1) " m")
                (strcat "  ③ 绝对压降: ΔU = " (rtos imp 2 2) " x " (rtos rho 2 5) " x " (rtos w-loop 2 1) " / " (pv:fmt-kw area) " = " (rtos w-dvv 2 2) " V")
                (strcat "  ④ 相对压降: ΔU% = " (rtos w-dvv 2 2) " / " (rtos w-ustr 2 1) " x 100% = " (rtos w-dvp 2 2) "% -> " (if (<= w-dvp 1.50) "合格 (<= 1.50%)" (strcat "超标 (>1.50%, 升级 6mm2 降至 " (rtos w-v6 2 2) "%)")))
                (strcat "  ⑤ 峰值线损: ΔP = " (rtos imp 2 2) "^2 x " (rtos rho 2 5) " x " (rtos w-loop 2 1) " / " (pv:fmt-kw area) " = " (rtos w-lossw 2 1) " W")
              )
            )
          )
        )
      )
      (setq lines
        (append lines
          (list
            ""
            "【五、桥架 / 线槽规格选型验算 (填充率 <= 40%)】"
            (strcat "  主通道最大并发: n_max = " (itoa max-cabs) " 根 (PV1-F 1x" (pv:fmt-kw area) "mm2 单根外径截面积 A_cab=" (rtos cab-od 2 1) " mm2)")
            (strcat "  最小需求截面积: A_req = " (itoa max-cabs) " x " (rtos cab-od 2 1) " / 0.40 = " (rtos req-area 2 0) " mm2")
            (strcat "  推荐镀锌桥架  : " tray-str " mm (实际填充率 " (rtos fill-pct 2 1) "% <= 40%)")
            ""
            "【六、工程采购与校核结论】"
            (strcat "  PV1-F 1x" (pv:fmt-kw area) "mm2 直流电缆采购估算总长 (含余量系数 " (rtos cab-k 2 2) "): " (rtos tot-buy 2 1) " m")
            (strcat "  最大单串压降: " (rtos max-vd 2 2) "% | 全区直流峰值线损合计: " (rtos tot-loss 2 1) " W | 超标串数: " (itoa over-cnt) " 串")
            "============================================================================================"
          )
        )
      )
    )
  )

  (list lines
        tbl-rows
        (list (length items) tot-mods tot-jc tot-jm tot-lp tot-ln tot-loop tot-buy
              max-vd over-cnt tot-loss tray-str fill-pct rho eff-reach max-cabs req-area worst-it))
)

;; 导出全中文 GBK 工程计算书文档 (.txt，Windows 11 记事本/Word 双击直开零乱码)
(defun pv:export-calc-doc (filepath mode items params max-cables-in / res fp ln)
  (setq res (pv:build-calc-sheet mode items params max-cables-in nil)
        fp  (open filepath "w"))
  (if (not fp)
    nil
    (progn
      (foreach ln (car res)
        (write-line ln fp)
      )
      (close fp)
      T
    )
  )
)

;; 在 AutoCAD 图纸中用纯 entmake 绘制标准全中文「光伏直流电缆算量与压降校核计算书」表格
(defun pv:draw-cad-calc-table (ins-pt txt-h mode items params max-cables-in
                               / sheet tbl-rows meta
                                 cpos cneg cbend minj adj crs edrop cab-k area temp vmp imp
                                 tot-s tot-m tot-jm tot-lp tot-ln tot-loop tot-buy
                                 max-vd over-cnt tot-loss tray-str fill-pct rho eff-reach max-cabs req-area worst-it
                                 col-w col-x x0 y0 tot-w title-h note-h row-h border-w
                                 x-cur cw y-info y-hdr y-data y-tot y-bot y-end
                                 headers ci cx cy idx r col-c h-cur
                                 w-sid w-mc w-jm w-lp w-ln w-loop w-ustr w-dvv w-dvp w-lossw
                                 info-lines foot-lines ln x-line ln-y)
  (setq sheet    (pv:build-calc-sheet mode items params max-cables-in nil)
        tbl-rows (cadr sheet)
        meta     (caddr sheet)
        cpos (nth 0 params) cneg (nth 1 params) cbend (nth 2 params)
        adj  (nth 4 params) crs  (nth 5 params) edrop (nth 6 params)
        cab-k (nth 7 params) area (nth 8 params) temp (nth 9 params)
        vmp  (nth 10 params) imp (nth 11 params)
        tot-s (nth 0 meta) tot-m (nth 1 meta) tot-jm (nth 3 meta)
        tot-lp (nth 4 meta) tot-ln (nth 5 meta) tot-loop (nth 6 meta)
        tot-buy (nth 7 meta) max-vd (nth 8 meta) over-cnt (nth 9 meta)
        tot-loss (nth 10 meta) tray-str (nth 11 meta) fill-pct (nth 12 meta)
        rho (nth 13 meta) eff-reach (nth 14 meta) max-cabs (nth 15 meta)
        req-area (nth 16 meta) worst-it (nth 17 meta))

  ;; 11 列: 序号 组串编号 块数 跳线(m) +引出(m) -引出(m) 全回路(m) 采购长(m) 压降(%) 线损(W) 校核
  (setq col-w    (mapcar '(lambda (k) (* k txt-h)) '(4.2 10.0 4.5 6.8 7.2 7.2 7.5 7.5 6.8 6.8 5.5))
        x0       (car ins-pt)
        y0       (cadr ins-pt)
        title-h  (* 2.8 txt-h)
        row-h    (* 2.1 txt-h)
        note-h   (* 1.45 txt-h)
        border-w (* 0.08 txt-h))

  (setq x-cur x0 col-x nil)
  (foreach cw col-w
    (setq col-x (cons x-cur col-x) x-cur (+ x-cur cw))
  )
  (setq col-x (reverse col-x)
        tot-w (- x-cur x0))

  ;; 上部参数与计算公式说明区（6 行）
  (setq info-lines
    (list
      (strcat "【计算参数】自带线 +" (rtos cpos 2 0) "/-" (rtos cneg 2 0) "mm(损" (rtos cbend 2 0)
              "mm, 有效搭接" (rtos eff-reach 2 0) "mm) | 换排+" (rtos adj 2 2) "m | 跨通道+" (rtos crs 2 2)
              "m | 端头返线" (rtos edrop 2 1) "m/极 | 余量系数 " (rtos cab-k 2 2))
      (strcat "【电气条件】电缆 PV1-F 1x" (pv:fmt-kw area) "mm2 | 工作温度 T=" (rtos temp 2 0)
              "℃ (铜电阻率 ρ_T=" (rtos rho 2 5) " Ω·mm2/m) | 组件 Vmp=" (rtos vmp 2 1) "V, Imp=" (rtos imp 2 2) "A")
      "【公式 1~3】L_跳 = max(L_min, (D_jb - L_eff)/1000 + H_空间) ; L_引+/- = max(0, L_平面 - L_自带有效) + H_端头 ; L_采购 = (L_跳+L_引++L_引-) x K"
      "【公式 4~5】压降 ΔU = Imp·ρ_T·L_回路 / S (V) ; ΔU% = ΔU / (N·Vmp) x 100% (<=1.5%合格) ; 线损 ΔP = Imp^2·ρ_T·L_回路 / S (W)"
    )
  )

  ;; 底部最不利串演算与桥架选型结论区（4 行）
  (setq foot-lines
    (if worst-it
      (progn
        (setq w-sid (nth 0 worst-it) w-mc (nth 1 worst-it) w-jm (nth 2 worst-it)
              w-lp (nth 3 worst-it) w-ln (nth 4 worst-it) w-loop (nth 5 worst-it)
              w-ustr (nth 6 worst-it) w-dvv (nth 7 worst-it) w-dvp (nth 8 worst-it)
              w-lossw (nth 9 worst-it))
        (list
          (strcat "【最不利串验算】" w-sid " (" (itoa w-mc) "块): U_str=" (itoa w-mc) "x" (rtos vmp 2 1) "=" (rtos w-ustr 2 1)
                  "V ; L_回路=" (rtos w-jm 2 1) "+" (rtos w-lp 2 1) "+" (rtos w-ln 2 1) "=" (rtos w-loop 2 1) "m")
          (strcat "  ΔU = " (rtos imp 2 2) "x" (rtos rho 2 5) "x" (rtos w-loop 2 1) "/" (pv:fmt-kw area) "=" (rtos w-dvv 2 2)
                  "V ; ΔU% = " (rtos w-dvp 2 2) "% (" (if (<= w-dvp 1.50) "合格 <=1.5%" "超标 >1.5%, 建议升级6mm2")
                  ") ; 峰值线损 ΔP = " (rtos w-lossw 2 1) "W")
          (strcat "【桥架选型验算】主通道最大并发 n_max=" (itoa max-cabs) " 根 -> 需求截面积 A_req=" (rtos req-area 2 0)
                  "mm2 -> 推荐镀锌桥架 " tray-str " mm (填充率 " (rtos fill-pct 2 1) "% <= 40%)")
          (strcat "【采购总计结论】PV1-F 1x" (pv:fmt-kw area) "mm2 采购估算总长: " (rtos tot-buy 2 1)
                  " m | 最大压降: " (rtos max-vd 2 2) "% | 全区峰值线损: " (rtos tot-loss 2 1)
                  " W | " (if (= over-cnt 0) "全部组串压降合格" (strcat "有 " (itoa over-cnt) " 串超 1.5%")))
        )
      )
      (list
        (strcat "【桥架选型】主通道最大并发 " (itoa max-cabs) " 根 -> 推荐镀锌桥架 " tray-str " mm (填充率 " (rtos fill-pct 2 1) "%)")
      )
    )
  )

  (setq y-info (- y0 title-h)
        y-hdr  (- y-info (* (+ (length info-lines) 0.6) note-h))
        y-data (- y-hdr row-h)
        y-tot  (- y-data (* (length tbl-rows) row-h))
        y-bot  (- y-tot row-h)
        y-end  (- y-bot (* (+ (length foot-lines) 0.6) note-h)))

  ;; 1. 外边框加粗闭合多段线
  (entmake
    (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") '(8 . "PV_TABLE")
          '(100 . "AcDbPolyline") '(90 . 4) '(70 . 1) (cons 43 border-w)
          (cons 10 (list x0 y0))
          (cons 10 (list (+ x0 tot-w) y0))
          (cons 10 (list (+ x0 tot-w) y-end))
          (cons 10 (list x0 y-end)))
  )

  ;; 2. 标题栏
  (pv:draw-text (list (+ x0 (/ tot-w 2.0)) (- y0 (/ title-h 2.0)))
                (if (= mode "ACTUAL")
                  "光伏直流电缆算量、压降校核与桥架选型计算书 (实测)"
                  "光伏直流电缆算量、压降校核与桥架选型计算书 (试算)")
                (* 1.20 txt-h) 0.0 "PV_TABLE" nil)
  (pv:draw-pline (list (list x0 y-info) (list (+ x0 tot-w) y-info)) "PV_TABLE" (* 0.06 txt-h) nil)

  ;; 3. 上部参数与公式区
  (setq ln-y (- y-info (* 0.95 note-h)))
  (foreach ln info-lines
    (pv:draw-text-left (list (+ x0 (* 0.8 txt-h)) ln-y) ln (* 0.72 txt-h) "PV_TABLE" 7)
    (setq ln-y (- ln-y note-h))
  )
  (pv:draw-pline (list (list x0 y-hdr) (list (+ x0 tot-w) y-hdr)) "PV_TABLE" (* 0.06 txt-h) nil)

  ;; 4. 表头行
  (setq headers '("序号" "组串编号" "块数" "跳线(m)" "+引出(m)" "-引出(m)" "全回路(m)" "采购长(m)" "压降(%)" "线损(W)" "校核")
        cy (- y-hdr (/ row-h 2.0))
        ci 0)
  (while (< ci (length headers))
    (setq cx (+ (nth ci col-x) (/ (nth ci col-w) 2.0)))
    (pv:draw-text (list cx cy) (nth ci headers) (* 0.92 txt-h) 0.0 "PV_TABLE" 2)
    (setq ci (1+ ci))
  )
  (pv:draw-pline (list (list x0 y-data) (list (+ x0 tot-w) y-data)) "PV_TABLE" (* 0.06 txt-h) nil)

  ;; 5. 逐串数据行
  (setq idx 0)
  (foreach r tbl-rows
    (setq cy    (- y-data (* (+ idx 0.5) row-h))
          col-c (if (= (nth 10 r) "超标!") 1 nil)
          ci    0)
    (while (< ci 11)
      (setq cx (+ (nth ci col-x) (/ (nth ci col-w) 2.0)))
      (pv:draw-text (list cx cy) (nth ci r) (* 0.85 txt-h) 0.0 "PV_TABLE" col-c)
      (setq ci (1+ ci))
    )
    (setq idx (1+ idx))
    (pv:draw-line (list x0 (- y-data (* idx row-h)))
                  (list (+ x0 tot-w) (- y-data (* idx row-h)))
                  "PV_TABLE" nil)
  )

  ;; 6. 合计行
  (pv:draw-pline (list (list x0 y-tot) (list (+ x0 tot-w) y-tot)) "PV_TABLE" (* 0.06 txt-h) nil)
  (setq r (list "合计" (strcat (itoa tot-s) "串") (itoa tot-m) (rtos tot-jm 2 1)
                (rtos tot-lp 2 1) (rtos tot-ln 2 1) (rtos tot-loop 2 1) (rtos tot-buy 2 1)
                (rtos max-vd 2 2) (rtos tot-loss 2 1) (if (= over-cnt 0) "全合格" (strcat (itoa over-cnt) "串超")))
        cy (- y-tot (/ row-h 2.0))
        ci 0)
  (while (< ci 11)
    (setq cx (+ (nth ci col-x) (/ (nth ci col-w) 2.0)))
    (pv:draw-text (list cx cy) (nth ci r) (* 0.92 txt-h) 0.0 "PV_TABLE" 3)
    (setq ci (1+ ci))
  )
  (pv:draw-pline (list (list x0 y-bot) (list (+ x0 tot-w) y-bot)) "PV_TABLE" (* 0.06 txt-h) nil)

  ;; 7. 表格内部竖线（仅在表格区 y-hdr ~ y-bot）
  (foreach x-line (cdr col-x)
    (pv:draw-line (list x-line y-hdr) (list x-line y-bot) "PV_TABLE" nil)
  )

  ;; 8. 底部最不利串演算与桥架选型结论区
  (setq ln-y (- y-bot (* 0.95 note-h)))
  (foreach ln foot-lines
    (pv:draw-text-left (list (+ x0 (* 0.8 txt-h)) ln-y) ln (* 0.75 txt-h) "PV_TABLE" 3)
    (setq ln-y (- ln-y note-h))
  )
)

;; 独立子面板: 直流电缆算量、通道排线与压降校核详细计算书 (支持 3 档窗口尺寸实时切换 + 导出文档 + 生成 CAD 表格)
;; 返回: "OK"(已保存参数) | "CAD_TABLE"(已保存参数并请求生成CAD计算书表格) | nil(取消/关闭)
(defun pv:show-cable-calc-dialog (mode src-data mod-dx mod-dy max-cables-in
                                  / dcl-id dlg-res ret-code
                                    sz-codes sz-labels lb find-sz-idx
                                    cur-cpos cur-cneg cur-cbend cur-minj cur-adj cur-crs cur-edrop
                                    cur-cabk cur-area cur-temp cur-vmp cur-imp cur-pn cur-bnd cur-ref cur-ndash
                                    cur-items cur-params
                                    build-items read-inputs save-globals refresh-sheet on-export-doc on-finish)
  (setq sz-codes  '("S" "M" "L")
        sz-labels '("紧凑 (小屏笔记本)" "标准 (默认)" "宽屏 (大显示器)"))

  (defun find-sz-idx (code)
    (cond ((= code "S") 0) ((= code "L") 2) (T 1))
  )

  ;; 构造逐串明细列表供计算书引擎使用
  (defun build-items (/ all-strs inv-plan id-mode grps k g inv-nm parsed-id gi li sm sid jinfo
                        ded-p ded-n est-l out rec)
    (setq out nil)
    (if (= mode "ACTUAL")
      ;; 实测图纸模式: src-data 为 pv:read-string-record 记录列表
      (foreach rec src-data
        (setq out
          (cons (list (nth 1 rec) (nth 3 rec) (nth 13 rec) (nth 5 rec) (nth 6 rec) (nth 7 rec))
                out))
      )
      ;; 试算预览模式: src-data 为 (list all-strs inv-plan id-mode)
      (progn
        (setq all-strs (nth 0 src-data)
              inv-plan (nth 1 src-data)
              id-mode  (nth 2 src-data)
              grps     (pv:slice-strings-by-plan all-strs inv-plan)
              parsed-id (pv:parse-id *PV-STR-PRE*)
              ded-p    (/ (max 0.0 (- cur-cpos (* 0.5 cur-cbend))) 1000.0)
              ded-n    (/ (max 0.0 (- cur-cneg (* 0.5 cur-cbend))) 1000.0)
              est-l    (+ (max 0.0 (- cur-ref ded-p)) cur-edrop)
              gi       0
              k        0)
        (while (< k (length grps))
          (setq g      (nth k grps)
                inv-nm (if (< k (length inv-plan)) (nth 0 (nth k inv-plan)) (strcat (itoa (1+ k)) "#INV"))
                li     0)
          (foreach sm g
            (setq sid   (if (= id-mode "I")
                          (strcat inv-nm "-" (pv:pad-int (1+ li) 2))
                          (pv:format-id parsed-id gi))
                  jinfo (pv:calc-string-jumper-len sm mod-dx mod-dy
                                                   cur-cpos cur-cneg cur-cbend
                                                   cur-adj cur-crs cur-minj)
                  out   (cons (list sid (length sm) (cadr jinfo) (car jinfo)
                                    est-l (+ (max 0.0 (- cur-ref ded-n)) cur-edrop))
                              out)
                  li    (1+ li)
                  gi    (1+ gi))
          )
          (setq k (1+ k))
        )
      )
    )
    (reverse out)
  )

  ;; 读取并校验当前输入，返回 T 表示全部合法
  (defun read-inputs (strict-p / v1 v2 v3 v4 v5 v6 v7 v8 v9 v10 v11 v12 v13 v14 v15 err)
    (setq v1  (pv:parse-real (get_tile "ed_str_cpos"))
          v2  (pv:parse-real (get_tile "ed_str_cneg"))
          v3  (pv:parse-real (get_tile "ed_cab_bend"))
          v4  (pv:parse-real (get_tile "ed_min_jump"))
          v5  (pv:parse-real (get_tile "ed_adj_add"))
          v6  (pv:parse-real (get_tile "ed_crs_add"))
          v7  (pv:parse-real (get_tile "ed_end_drop"))
          v8  (pv:parse-real (get_tile "ed_cab_k"))
          v9  (pv:parse-real (get_tile "ed_cab_area"))
          v10 (pv:parse-real (get_tile "ed_cab_temp"))
          v11 (pv:parse-real (get_tile "ed_mod_vmp"))
          v12 (pv:parse-real (get_tile "ed_mod_imp"))
          v13 (pv:parse-real (get_tile "ed_pn_gap"))
          v14 (pv:parse-real (get_tile "ed_bnd_gap"))
          v15 (pv:parse-real (get_tile "ed_ref_dist"))
          err nil)
    (cond
      ((or (null v1) (< v1 0.0))   (setq err "自带正极线长(mm)必须 >= 0"))
      ((or (null v2) (< v2 0.0))   (setq err "自带负极线长(mm)必须 >= 0"))
      ((or (null v3) (< v3 0.0))   (setq err "接头损耗(mm)必须 >= 0"))
      ((or (null v4) (< v4 0.0))   (setq err "最小跳线(m)必须 >= 0"))
      ((or (null v5) (< v5 0.0))   (setq err "紧邻换排余量(m)必须 >= 0"))
      ((or (null v6) (< v6 0.0))   (setq err "跨通道余量(m)必须 >= 0"))
      ((or (null v7) (< v7 0.0))   (setq err "端头返线(m/极)必须 >= 0"))
      ((or (null v8) (<= v8 0.0))  (setq err "采购余量系数必须 > 0"))
      ((or (null v9) (<= v9 0.0))  (setq err "电缆截面(mm2)必须 > 0"))
      ((or (null v10) (< v10 -40.0) (> v10 150.0)) (setq err "导体温度必须在 -40 ~ 150℃ 之间"))
      ((or (null v11) (<= v11 0.0))(setq err "组件 Vmp(V) 必须 > 0"))
      ((or (null v12) (<= v12 0.0))(setq err "组件 Imp(A) 必须 > 0"))
      ((or (null v13) (< v13 0.0)) (setq err "正负贴邻距(mm)必须 >= 0"))
      ((or (null v14) (< v14 0.0)) (setq err "线束间距(mm)必须 >= 0"))
      ((and (= mode "TRIAL") (or (null v15) (< v15 0.0))) (setq err "试算单程距(m)必须 >= 0"))
      (T
       (setq cur-cpos v1 cur-cneg v2 cur-cbend v3 cur-minj v4 cur-adj v5 cur-crs v6
             cur-edrop v7 cur-cabk v8 cur-area v9 cur-temp v10 cur-vmp v11 cur-imp v12
             cur-pn v13 cur-bnd v14)
       (if (and v15 (>= v15 0.0)) (setq cur-ref v15))
      )
    )
    (if err
      (progn
        (if strict-p (set_tile "calc_status" (strcat "【提示】" err)))
        nil
      )
      T
    )
  )

  (defun save-globals ()
    (setq *PV-CABLE-POS*      cur-cpos
          *PV-CABLE-NEG*      cur-cneg
          *PV-CABLE-BEND*     cur-cbend
          *PV-MIN-JUMPER*     cur-minj
          *PV-ADJ-ROW-ADD*    cur-adj
          *PV-CROSS-ADD*      cur-crs
          *PV-END-DROP*       cur-edrop
          *PV-CABLE-K*        cur-cabk
          *PV-CABLE-AREA*     cur-area
          *PV-CABLE-TEMP*     cur-temp
          *PV-MOD-VMP*        cur-vmp
          *PV-MOD-IMP*        cur-imp
          *PV-HR-PN-GAP*      cur-pn
          *PV-HR-BUNDLE-GAP*  cur-bnd
          *PV-CALC-REF-DIST*  cur-ref
          *PV-NEG-DASHED*     cur-ndash)
  )

  (defun refresh-sheet (/ sheet lines meta ln)
    (read-inputs nil)
    (setq cur-params (list cur-cpos cur-cneg cur-cbend cur-minj cur-adj cur-crs cur-edrop
                           cur-cabk cur-area cur-temp cur-vmp cur-imp cur-pn cur-bnd cur-ref)
          cur-items  (build-items)
          sheet      (pv:build-calc-sheet mode cur-items cur-params max-cables-in nil)
          lines      (car sheet)
          meta       (caddr sheet))
    (start_list "lst_calc_detail" 3)
    (foreach ln lines (add_list ln))
    (end_list)
    (set_tile "calc_status"
      (strcat "已刷新 | 采购估算: " (rtos (nth 7 meta) 2 1) "m | 最大压降: "
              (rtos (nth 8 meta) 2 2) "% (" (if (= (nth 9 meta) 0) "全合格" (strcat (itoa (nth 9 meta)) "串超标!"))
              ") | 建议桥架: " (nth 11 meta) "mm (" (rtos (nth 12 meta) 2 1) "%)")
    )
  )

  (defun on-export-doc (/ fpath)
    (if (read-inputs T)
      (progn
        (refresh-sheet)
        (setq fpath (getfiled "导出光伏直流电缆计算书文档 (.txt)" "PV_DC_Cable_Calc_Report.txt" "txt" 1))
        (if fpath
          (if (pv:export-calc-doc fpath mode cur-items cur-params max-cables-in)
            (progn
              (set_tile "calc_status" (strcat "【成功】已导出全中文计算书并自动打开: " fpath))
              (pv:open-win-file fpath)
            )
            (set_tile "calc_status" "【错误】无法写入文档文件，请检查目录写入权限。")
          )
        )
      )
    )
  )

  (defun on-finish (code)
    (if (read-inputs T)
      (progn
        (save-globals)
        (done_dialog code)
      )
    )
  )

  ;; 初始化局部参数
  (setq cur-cpos  *PV-CABLE-POS*
        cur-cneg  *PV-CABLE-NEG*
        cur-cbend *PV-CABLE-BEND*
        cur-minj  *PV-MIN-JUMPER*
        cur-adj   *PV-ADJ-ROW-ADD*
        cur-crs   *PV-CROSS-ADD*
        cur-edrop *PV-END-DROP*
        cur-cabk  *PV-CABLE-K*
        cur-area  *PV-CABLE-AREA*
        cur-temp  *PV-CABLE-TEMP*
        cur-vmp   *PV-MOD-VMP*
        cur-imp   *PV-MOD-IMP*
        cur-pn    *PV-HR-PN-GAP*
        cur-bnd   *PV-HR-BUNDLE-GAP*
        cur-ref   *PV-CALC-REF-DIST*
        cur-ndash *PV-NEG-DASHED*
        dcl-id    (pv:load-dcl)
        dlg-res   2
        ret-code  nil)

  (if (< dcl-id 0)
    (progn
      (princ "\n[错误] 无法加载 PVDesignHelper.dcl 面板文件。")
      nil
    )
    (progn
      (while (= dlg-res 2)
        (if (new_dialog (pv:dlg-name-for-size "pv_cable_calc_dlg" *PV-DLG-SIZE*) dcl-id)
          (progn
            (start_list "pop_dlg_size" 3)
            (foreach lb sz-labels (add_list lb))
            (end_list)
            (set_tile "pop_dlg_size" (itoa (find-sz-idx *PV-DLG-SIZE*)))
            (set_tile "txt_calc_mode"
              (if (= mode "ACTUAL") "模式: 实测图纸模式 (按实际路径)" "模式: 试算预览 (按参考单程距)"))

            (set_tile "ed_str_cpos" (rtos cur-cpos  2 0))
            (set_tile "ed_str_cneg" (rtos cur-cneg  2 0))
            (set_tile "ed_cab_bend" (rtos cur-cbend 2 0))
            (set_tile "ed_min_jump" (rtos cur-minj  2 2))
            (set_tile "ed_adj_add"  (rtos cur-adj   2 2))
            (set_tile "ed_crs_add"  (rtos cur-crs   2 2))
            (set_tile "ed_end_drop" (rtos cur-edrop 2 2))
            (set_tile "ed_cab_k"    (rtos cur-cabk  2 2))
            (set_tile "ed_cab_area" (pv:fmt-kw cur-area))
            (set_tile "ed_cab_temp" (rtos cur-temp  2 1))
            (set_tile "ed_mod_vmp"  (rtos cur-vmp   2 2))
            (set_tile "ed_mod_imp"  (rtos cur-imp   2 2))
            (set_tile "ed_pn_gap"   (rtos cur-pn    2 0))
            (set_tile "ed_bnd_gap"  (rtos cur-bnd   2 0))
            (set_tile "ed_ref_dist" (rtos cur-ref   2 1))
            (set_tile "tg_neg_dash" (if cur-ndash "1" "0"))
            (mode_tile "ed_ref_dist" (if (= mode "ACTUAL") 1 0))

            (refresh-sheet)

            (action_tile "pop_dlg_size" "(read-inputs nil) (setq *PV-DLG-SIZE* (nth (atoi $value) sz-codes)) (done_dialog 2)")
            (action_tile "btn_sz_down"  "(read-inputs nil) (setq *PV-DLG-SIZE* (pv:size-step *PV-DLG-SIZE* -1)) (done_dialog 2)")
            (action_tile "btn_sz_up"    "(read-inputs nil) (setq *PV-DLG-SIZE* (pv:size-step *PV-DLG-SIZE* 1)) (done_dialog 2)")
            (action_tile "tg_neg_dash"  "(setq cur-ndash (= $value \"1\"))")
            (action_tile "btn_recalc"   "(if (read-inputs T) (refresh-sheet))")
            (action_tile "btn_exp_doc"  "(on-export-doc)")
            (action_tile "btn_cad_tbl"  "(on-finish 3)")
            (action_tile "btn_ok"       "(on-finish 1)")
            (action_tile "btn_cancel"   "(done_dialog 0)")
            (setq dlg-res (start_dialog))
          )
          (progn
            (princ "\n[错误] 初始化电缆计算书面板失败。")
            (setq dlg-res 0)
          )
        )
      )
      (unload_dialog dcl-id)
      (cond
        ((= dlg-res 3) "CAD_TABLE")
        ((= dlg-res 1) "OK")
        (T nil)
      )
    )
  )
)


;;; ============================================================================
;;; PVSTRING 可视化面板：主起串角优选+单串折回纠偏、逆变器功率配置与排布选项
;;; 返回 (list all-strs rem-mods inv-plan id-mode place-inv-p show-hr-p inv-dir inv-auto-p clear-str-p area-note-p cross-cnt chosen-corner opt-str-cnt)
;;;   inv-plan 元素格式: (list inv-name inv-kw str-cnt)
;;; ============================================================================
(defun pv:show-string-dialog (rows total-mods mod-dx mod-dy init-inv-start pre-scan
                              / dcl-id dlg-res calc-res want-calc-tbl
                                cur-wp cur-str-n cur-mode cur-corner cur-keep-rem
                                cur-main-kw cur-dcac cur-max-str cur-inv-start cur-hr-mode
                                cur-tune-len
                                cur-id-mode cur-str-pre cur-place-inv cur-show-hr
                                cur-inv-dir cur-inv-auto cur-clear-str cur-area-note
                                all-strs rem-mods cross-cnt chosen-corner opt-str-cnt inv-plan cur-idx
                                sz-codes sz-labels lb find-sz-idx
                                mode-codes mode-labels corner-codes corner-labels
                                inv-dir-codes inv-dir-labels hr-mode-codes hr-mode-labels
                                main-kw-vals main-kw-labels
                                sel-kw-vals sel-kw-labels id-mode-codes id-mode-labels
                                recompute-strings auto-rebuild-plan slice-dc-info
                                format-inv-row refresh-inv-list load-sel-editor
                                sync-inv-opt-states refresh-str-opts refresh-cab-preview
                                apply-sel-editor on-top-param-change on-inv-start-change
                                on-add-inv on-del-inv on-cap-alloc on-fit-kw on-ok
                                find-idx-real find-idx-str
                                pre-str-c pre-hr-c pre-inv-c has-safety-warn)

  (defun find-idx-real (lst val / i res)
    (setq i 0 res nil)
    (foreach it lst
      (if (and (null res) (< (abs (- it val)) 1e-3))
        (setq res i)
      )
      (setq i (1+ i))
    )
    res
  )

  (defun find-idx-str (lst val / i res)
    (setq i 0 res 0)
    (foreach it lst
      (if (= it val) (setq res i))
      (setq i (1+ i))
    )
    res
  )

  ;; 按当前逆变器计划中第 idx 台之前的串数偏移，计算第 idx 台实际包含的组件块数、直流 kWp 与每串块数范围
  ;; 返回: (list mods kwp min-slen max-slen)
  (defun slice-dc-info (target-idx / offset i it cnt mods kwp s sl min-l max-l)
    (setq offset 0 i 0)
    (while (< i target-idx)
      (setq offset (+ offset (nth 2 (nth i inv-plan)))
            i      (1+ i))
    )
    (setq it    (nth target-idx inv-plan)
          cnt   (nth 2 it)
          mods  0
          min-l 99999
          max-l 0
          i     0)
    (while (and (< i cnt) (< (+ offset i) (length all-strs)))
      (setq s    (nth (+ offset i) all-strs)
            sl   (length s)
            mods (+ mods sl)
            i    (1+ i))
      (if (< sl min-l) (setq min-l sl))
      (if (> sl max-l) (setq max-l sl))
    )
    (if (= max-l 0) (setq min-l 0))
    (setq kwp (/ (* mods cur-wp) 1000.0))
    (list mods kwp min-l max-l)
  )

  ;; 格式化 list_box 中的单台逆变器行（含每串块数与容配比偏高/偏低安全提醒标记）
  (defun format-inv-row (idx / it nm kw sc info mods kwp min-l max-l str-desc ratio ratio-str flag-s)
    (setq it    (nth idx inv-plan)
          nm    (nth 0 it)
          kw    (nth 1 it)
          sc    (nth 2 it)
          info  (slice-dc-info idx)
          mods  (nth 0 info)
          kwp   (nth 1 info)
          min-l (nth 2 info)
          max-l (nth 3 info)
          str-desc (if (and (> sc 0) (> min-l 0) (= min-l max-l))
                     (strcat (pv:pad-left (itoa sc) 2) "串x" (pv:pad-left (itoa min-l) 2)
                             "(" (pv:pad-left (itoa mods) 3) "块)")
                     (strcat (pv:pad-left (itoa sc) 2) "串(" (pv:pad-left (itoa mods) 3) "块)  "))
          ratio (if (> kw 1e-4) (/ kwp kw) 0.0)
          ratio-str (if (> kw 1e-4) (rtos ratio 2 2) " -  ")
          flag-s (cond
                   ((and (> kw 1e-4) (> ratio 1.35)) " [偏高!]")
                   ((and (> kw 1e-4) (> kwp 0.0) (< ratio 0.85)) " [偏低]")
                   (T "")))
    (strcat (pv:pad-int (1+ idx) 2) " | "
            (pv:pad-right nm 9) " | "
            (pv:pad-left (pv:fmt-kw kw) 5) " kW | "
            str-desc " | "
            (pv:pad-left (rtos kwp 2 2) 7) " kWp | 比"
            ratio-str flag-s)
  )

  ;; 刷新顶部组件汇总、逆变器列表、底部合计栏（含容配极差）与安全校验提醒
  (defun refresh-inv-list (/ i tot-str assigned tot-ac-kw wired-mods tot-dc-kwp max-s-len s
                             ratio-s spread-s warn-s hi-cnt lo-cnt min-r max-r it info kwp kw r safety-msg)
    (setq tot-str    (length all-strs)
          wired-mods 0
          max-s-len  0)
    (foreach s all-strs
      (setq wired-mods (+ wired-mods (length s)))
      (if (> (length s) max-s-len) (setq max-s-len (length s)))
    )
    (setq tot-dc-kwp (/ (* wired-mods cur-wp) 1000.0))

    (set_tile "txt_summary"
      (strcat "已选: " (itoa total-mods) "块("
              (rtos (/ (* total-mods cur-wp) 1000.0) 2 1) "kWp) | "
              "组串: " (itoa tot-str) "串(余" (itoa (length rem-mods)) "块) | "
              "主起串: " chosen-corner
              (if (> opt-str-cnt 0) (strcat "(单串纠偏" (itoa opt-str-cnt) "串)") "")
              " | 跨通道: " (itoa cross-cnt))
    )

    (start_list "inv_list" 3)
    (setq i 0 assigned 0 tot-ac-kw 0.0 hi-cnt 0 lo-cnt 0 min-r 1e30 max-r -1e30)
    (while (< i (length inv-plan))
      (add_list (format-inv-row i))
      (setq it        (nth i inv-plan)
            kw        (nth 1 it)
            info      (slice-dc-info i)
            kwp       (cadr info)
            tot-ac-kw (+ tot-ac-kw kw)
            assigned  (+ assigned (nth 2 it)))
      (if (> kw 1e-4)
        (progn
          (setq r (/ kwp kw))
          (if (< r min-r) (setq min-r r))
          (if (> r max-r) (setq max-r r))
          (if (> r 1.35) (setq hi-cnt (1+ hi-cnt)))
          (if (and (> kwp 0.0) (< r 0.85)) (setq lo-cnt (1+ lo-cnt)))
        )
      )
      (setq i (1+ i))
    )
    (end_list)

    (if (and inv-plan (>= cur-idx (length inv-plan)))
      (setq cur-idx (1- (length inv-plan)))
    )
    (if (and inv-plan (< cur-idx 0)) (setq cur-idx 0))
    (if inv-plan (set_tile "inv_list" (itoa cur-idx)))

    (setq ratio-s  (if (> tot-ac-kw 1e-4) (rtos (/ tot-dc-kwp tot-ac-kw) 2 2) "-")
          spread-s (if (and (> (length inv-plan) 1) (< min-r 1e20))
                     (strcat " (极差" (rtos (- max-r min-r) 2 2) ")")
                     "")
          warn-s   (cond
                     ((= tot-str 0) " [无有效组串]")
                     ((< assigned tot-str) (strcat " [差 " (itoa (- tot-str assigned)) " 串未分配!]"))
                     ((> assigned tot-str) (strcat " [多分配 " (itoa (- assigned tot-str)) " 串!]"))
                     (T " [已全部匹配]")
                   ))
    (set_tile "txt_inv_tot"
      (strcat "合计: " (itoa (length inv-plan)) " 台 | 交流: "
              (pv:fmt-kw tot-ac-kw) " kW | 已配: "
              (itoa assigned) "/" (itoa tot-str) " 串 | 容配比: "
              ratio-s spread-s warn-s)
    )

    ;; 安全校核提醒（每串块数 > 24 提示开路电压，容配比超范围提示）
    (setq safety-msg "")
    (if (> (max cur-str-n max-s-len) 24)
      (setq safety-msg (strcat safety-msg "【电压提醒】存在每串 " (itoa (max cur-str-n max-s-len)) " 块(>24)，请复核低温开路电压！ "))
    )
    (if (> hi-cnt 0)
      (setq safety-msg (strcat safety-msg "【容配提醒】有 " (itoa hi-cnt) " 台容配比 >1.35(偏高)。 "))
    )
    (if (> lo-cnt 0)
      (setq safety-msg (strcat safety-msg "【容配提醒】有 " (itoa lo-cnt) " 台容配比 <0.85(偏低)。"))
    )
    (if (> (strlen safety-msg) 0)
      (progn
        (setq has-safety-warn T)
        (set_tile "str_status" safety-msg)
      )
      (setq has-safety-warn nil)
    )
    (refresh-cab-preview)
  )

  ;; 刷新主面板电缆算量摘要行（详细参数在独立子面板「电缆算量与压降计算书」中编辑与验算）
  (defun refresh-cab-preview (/ jres jm jc)
    (setq jres (pv:calc-all-strings-jumpers all-strs mod-dx mod-dy
                                            *PV-CABLE-POS* *PV-CABLE-NEG* *PV-CABLE-BEND*
                                            *PV-ADJ-ROW-ADD* *PV-CROSS-ADD* *PV-MIN-JUMPER*)
          jm   (car jres)
          jc   (cadr jres))
    (set_tile "txt_cab_brief"
      (strcat "自带+" (rtos *PV-CABLE-POS* 2 0) "/-" (rtos *PV-CABLE-NEG* 2 0)
              "mm | 1x" (pv:fmt-kw *PV-CABLE-AREA*) "mm2(" (rtos *PV-CABLE-TEMP* 2 0)
              "℃) | 贴邻" (rtos *PV-HR-PN-GAP* 2 0) "mm | 跳线" (itoa jc) "处/" (rtos jm 2 1) "m"
              (if want-calc-tbl " [已选生成CAD计算书]" ""))
    )
  )

  ;; 将当前选中逆变器写入底部手动编辑区
  (defun load-sel-editor (/ it kw kw-idx dis)
    (setq dis (if inv-plan 0 1))
    (mode_tile "ed_sel_name"   dis)
    (mode_tile "pop_sel_kw"    dis)
    (mode_tile "ed_sel_kw"     dis)
    (mode_tile "ed_sel_str"    dis)
    (mode_tile "btn_apply_inv" dis)
    (mode_tile "btn_fit_kw"    dis)
    (mode_tile "btn_del_inv"   (if (> (length inv-plan) 1) 0 1))
    (if inv-plan
      (progn
        (setq it     (nth cur-idx inv-plan)
              kw     (nth 1 it)
              kw-idx (find-idx-real sel-kw-vals kw))
        (set_tile "ed_sel_name" (nth 0 it))
        (set_tile "ed_sel_kw"   (pv:fmt-kw kw))
        (set_tile "ed_sel_str"  (itoa (nth 2 it)))
        (set_tile "pop_sel_kw"  (itoa (if kw-idx kw-idx (length sel-kw-vals))))
      )
      (progn
        (set_tile "ed_sel_name" "")
        (set_tile "ed_sel_kw"   "")
        (set_tile "ed_sel_str"  "")
      )
    )
  )

  ;; 同步逆变器排布相关控件的启用/置灰状态，并实时刷新可视化勾选状态栏
  (defun refresh-str-opts (/ s-inv s-hr s-auto s-clr s-note s-rem)
    (setq s-inv  (if cur-place-inv "[√]布置逆变器" "[ ]布置逆变器")
          s-hr   (cond ((not cur-place-inv) "[×]汇流线(停用)")
                       ((not cur-show-hr)   "[ ]汇流线(不绘)")
                       ((= cur-hr-mode "D") "[√]正负双线沿通道")
                       (T                   "[√]单线示意"))
          s-auto (cond ((not cur-place-inv) "[×]自动排齐(停用)")
                       (cur-inv-auto        "[√]自动排齐")
                       (T                   "[ ]自动排齐"))
          s-clr  (if cur-clear-str "[√]清除旧接线" "[ ]清除旧接线")
          s-note (if cur-area-note "[√]概览框"     "[ ]概览框")
          s-rem  (if cur-keep-rem  "  [√]余量成串" ""))
    (set_tile "txt_str_opts"
      (strcat "当前勾选: " s-inv "  " s-hr "  " s-auto "  " s-clr "  " s-note s-rem))
  )

  (defun sync-inv-opt-states (/ dis dis-hr)
    (setq dis    (if cur-place-inv 0 1)
          dis-hr (if (and cur-place-inv cur-show-hr) 0 1))
    (mode_tile "tg_show_hr"  dis)
    (mode_tile "pop_inv_dir" dis)
    (mode_tile "tg_inv_auto" dis)
    (mode_tile "pop_hr_mode" dis-hr)
    (refresh-str-opts)
  )

  ;; 重新切分组串（通道优先 + 主起串角优选 + 仅对折回单串自动纠偏起串角）
  (defun recompute-strings (/ res)
    (setq res           (pv:resolve-strings-with-auto-opt rows mod-dx mod-dy cur-str-n cur-mode cur-corner cur-keep-rem)
          all-strs      (nth 0 res)
          rem-mods      (nth 1 res)
          cross-cnt     (nth 3 res)
          chosen-corner (nth 4 res)
          opt-str-cnt   (nth 5 res))
  )

  ;; 按方案 A 自动重算逆变器数量与每台功率
  (defun auto-rebuild-plan ()
    (setq inv-plan (pv:auto-size-inverters all-strs cur-wp cur-dcac cur-max-str cur-main-kw cur-inv-start)
          cur-idx  0)
    (refresh-inv-list)
    (load-sel-editor)
  )

  ;; 读取顶部参数并自动重算（功率变化时同步自动联动典型 Vmp / Imp）
  (defun on-top-param-change (/ vwp vsn vdc vmax vstart vi)
    (setq vwp    (pv:parse-real (get_tile "ed_str_wp"))
          vsn    (pv:parse-int  (get_tile "ed_str_n"))
          vdc    (pv:parse-real (get_tile "ed_dcac"))
          vmax   (pv:parse-int  (get_tile "ed_max_str"))
          vstart (pv:trim       (get_tile "ed_inv_start")))
    (if (and vwp (> vwp 0.0))
      (progn
        (if (> (abs (- vwp cur-wp)) 0.5)
          (progn
            (setq vi (pv:estimate-vmp-imp vwp)
                  *PV-MOD-VMP* (car vi)
                  *PV-MOD-IMP* (cadr vi))
          )
        )
        (setq cur-wp vwp)
      )
    )
    (if (and vsn (>= vsn 2))  (setq cur-str-n vsn))
    (if (and vdc (> vdc 0.3) (<= vdc 2.5)) (setq cur-dcac vdc))
    (if (and vmax (>= vmax 0)) (setq cur-max-str vmax))
    (if (> (strlen vstart) 0) (setq cur-inv-start vstart))
    (set_tile "str_status" "已按通道优先原则切分组串并自动更新逆变器台数与功率（方案A）。")
    (recompute-strings)
    (auto-rebuild-plan)
  )

  ;; 仅更改起始逆变器编号时，顺次刷新现有各台编号而不覆盖手动功率/串数
  (defun on-inv-start-change (/ vstart parsed new-plan k it)
    (setq vstart (pv:trim (get_tile "ed_inv_start")))
    (if (> (strlen vstart) 0)
      (progn
        (setq cur-inv-start vstart
              parsed (pv:parse-id cur-inv-start)
              new-plan nil
              k 0)
        (foreach it inv-plan
          (setq new-plan (cons (list (pv:format-id parsed k) (nth 1 it) (nth 2 it)) new-plan)
                k (1+ k))
        )
        (setq inv-plan (reverse new-plan))
        (refresh-inv-list)
        (load-sel-editor)
        (set_tile "str_status" (strcat "已按起始编号 " cur-inv-start " 顺延更新各台逆变器名称。"))
      )
    )
  )

  ;; 将底部手动编辑框内容应用到当前选中逆变器
  (defun apply-sel-editor (/ nm vkw vsc kw-idx)
    (if inv-plan
      (progn
        (setq nm  (pv:trim       (get_tile "ed_sel_name"))
              vkw (pv:parse-real (get_tile "ed_sel_kw"))
              vsc (pv:parse-int  (get_tile "ed_sel_str")))
        (cond
          ((= nm "")
           (set_tile "str_status" "【提示】逆变器名称不能为空。")
           (mode_tile "ed_sel_name" 2))
          ((or (null vkw) (<= vkw 0.0))
           (set_tile "str_status" "【提示】逆变器功率(kW)必须为大于 0 的数字。")
           (mode_tile "ed_sel_kw" 2))
          ((or (null vsc) (< vsc 0))
           (set_tile "str_status" "【提示】分配串数必须为大于等于 0 的整数。")
           (mode_tile "ed_sel_str" 2))
          (T
           (setq inv-plan (pv:replace-nth inv-plan cur-idx (list nm vkw vsc)))
           (setq kw-idx (find-idx-real sel-kw-vals vkw))
           (set_tile "pop_sel_kw" (itoa (if kw-idx kw-idx (length sel-kw-vals))))
           (refresh-inv-list)
           (set_tile "str_status"
             (strcat "已更新 " nm ": " (pv:fmt-kw vkw) " kW, " (itoa vsc) " 串。"))
          )
        )
      )
    )
  )

  ;; 仅按当前台已分配组串的直流功率自动重算本台额定功率
  (defun on-fit-kw (/ it info kwp new-kw)
    (if inv-plan
      (progn
        (setq it     (nth cur-idx inv-plan)
              info   (slice-dc-info cur-idx)
              kwp    (cadr info)
              new-kw (pv:pick-best-kw kwp cur-dcac))
        (setq inv-plan (pv:replace-nth inv-plan cur-idx (list (nth 0 it) new-kw (nth 2 it))))
        (refresh-inv-list)
        (load-sel-editor)
        (set_tile "str_status"
          (strcat "已按本台直流 " (rtos kwp 2 2) " kWp 自动匹配功率: " (pv:fmt-kw new-kw) " kW。"))
      )
    )
  )

  ;; 手动增加一台逆变器（严格保留其余各台已设好的容量不被篡改）
  (defun on-add-inv (/ parsed new-nm tot-str assigned diff last-idx last-it old-sc take remain
                       info1 kw1 base-kw)
    (setq tot-str  (length all-strs)
          parsed   (pv:parse-id cur-inv-start)
          new-nm   (pv:format-id parsed (length inv-plan))
          assigned 0)
    (foreach it inv-plan (setq assigned (+ assigned (nth 2 it))))
    (setq diff (- tot-str assigned))
    (cond
      ((> diff 0)
       ;; 若当前有未分配串，直接分配给新增台并自动配功率
       (setq inv-plan (append inv-plan (list (list new-nm 10.0 diff)))
             cur-idx  (1- (length inv-plan))
             info1    (slice-dc-info cur-idx)
             kw1      (pv:pick-best-kw (cadr info1) cur-dcac)
             inv-plan (pv:replace-nth inv-plan cur-idx (list new-nm kw1 diff)))
       (refresh-inv-list)
       (load-sel-editor)
       (set_tile "str_status"
         (strcat "已新增 " new-nm " (" (pv:fmt-kw kw1) " kW)，承接剩余 " (itoa diff) " 串。"))
      )
      ((and inv-plan (>= (nth 2 (nth cur-idx inv-plan)) 2))
       ;; 拆分当前选中台一半串数给新增台，保留原台容量不变，新增台默认继承同容量便于继续微调后点「按容量配组件」
       (setq last-it  (nth cur-idx inv-plan)
             base-kw  (nth 1 last-it)
             old-sc   (nth 2 last-it)
             take     (/ old-sc 2)
             remain   (- old-sc take)
             inv-plan (pv:replace-nth inv-plan cur-idx (list (nth 0 last-it) base-kw remain))
             inv-plan (append inv-plan (list (list new-nm base-kw take)))
             last-idx (1- (length inv-plan))
             cur-idx  last-idx)
       (refresh-inv-list)
       (load-sel-editor)
       (set_tile "str_status"
         (strcat "已新增 " new-nm " (" (pv:fmt-kw base-kw) " kW)，未改写其余台容量；修改好各台功率后可点「按容量配组件」。"))
      )
      (T
       (setq base-kw  (if inv-plan (nth 1 (nth cur-idx inv-plan)) 50.0)
             inv-plan (append inv-plan (list (list new-nm base-kw 0)))
             cur-idx  (1- (length inv-plan)))
       (refresh-inv-list)
       (load-sel-editor)
       (set_tile "str_status"
         (strcat "已新增 " new-nm " (" (pv:fmt-kw base-kw) " kW)，改好容量后请点击「按容量配组件」。"))
      )
    )
  )

  ;; 手动删除当前选中逆变器（将其串数并入相邻台，保留其余各台已设好的容量不被篡改）
  (defun on-del-inv (/ del-it del-sc keep-idx keep-it new-sc)
    (if (<= (length inv-plan) 1)
      (set_tile "str_status" "【提示】至少需要保留 1 台逆变器。")
      (progn
        (setq del-it   (nth cur-idx inv-plan)
              del-sc   (nth 2 del-it)
              inv-plan (pv:remove-nth inv-plan cur-idx)
              keep-idx (if (> cur-idx 0) (1- cur-idx) 0)
              keep-it  (nth keep-idx inv-plan)
              new-sc   (+ (nth 2 keep-it) del-sc)
              inv-plan (pv:replace-nth inv-plan keep-idx (list (nth 0 keep-it) (nth 1 keep-it) new-sc))
              cur-idx  keep-idx)
        (refresh-inv-list)
        (load-sel-editor)
        (set_tile "str_status"
          (strcat "已删除 " (nth 0 del-it) " 并保留其余各台容量不变；如需重新均衡组件请点击「按容量配组件」。"))
      )
    )
  )

  ;; 锁定当前各台逆变器已指定容量，按容量比例自动分配所接组件/组串数量，使不同容量逆变器容配比尽量一致
  (defun on-cap-alloc (/ vwp vsn vmax sel-nm sel-kw cur-it alloc-res new-plan size-list str-res
                         capped-p cap-tip min-r max-r i it info kw kwp r spread-str)
    ;; 1) 自动吸收底部编辑框中尚未点“应用”的功率/名称改动，避免漏点“应用”白算一次
    (if (and inv-plan (>= cur-idx 0) (< cur-idx (length inv-plan)))
      (progn
        (setq cur-it (nth cur-idx inv-plan)
              sel-nm (pv:trim       (get_tile "ed_sel_name"))
              sel-kw (pv:parse-real (get_tile "ed_sel_kw")))
        (if (and sel-kw (> sel-kw 0.0))
          (setq inv-plan (pv:replace-nth inv-plan cur-idx
                           (list (if (> (strlen sel-nm) 0) sel-nm (nth 0 cur-it))
                                 sel-kw
                                 (nth 2 cur-it))))
        )
      )
    )
    ;; 2) 同步顶部可能刚改过的功率/每串块数/最多串上限
    (setq vwp  (pv:parse-real (get_tile "ed_str_wp"))
          vsn  (pv:parse-int  (get_tile "ed_str_n"))
          vmax (pv:parse-int  (get_tile "ed_max_str")))
    (if (and vwp (> vwp 0.0)) (setq cur-wp vwp))
    (if (and vsn (>= vsn 2))  (setq cur-str-n vsn))
    (if (and vmax (>= vmax 0)) (setq cur-max-str vmax))
    (cond
      ((null inv-plan)
       (set_tile "str_status" "【提示】逆变器清单为空，请先点击「自动选型重算」。"))
      ((< total-mods 2)
       (set_tile "str_status" "【提示】已选组件数不足，无法分配。"))
      (cur-tune-len
       ;; 模式 2: 允许在 [基准串长-2, 基准串长+2] 内跨逆变器独立优选串长（同机串长一致），极致拉平容配比
       (setq alloc-res     (pv:allocate-modules-by-cap inv-plan total-mods cur-str-n cur-wp cur-max-str cur-keep-rem)
             new-plan      (nth 0 alloc-res)
             size-list     (nth 1 alloc-res)
             capped-p      (nth 3 alloc-res)
             str-res       (pv:resolve-strings-by-sizes rows mod-dx mod-dy size-list cur-mode cur-corner)
             all-strs      (nth 0 str-res)
             rem-mods      (nth 1 str-res)
             cross-cnt     (nth 3 str-res)
             chosen-corner (nth 4 str-res)
             opt-str-cnt   (nth 5 str-res)
             inv-plan      new-plan)
       (if (>= cur-idx (length inv-plan)) (setq cur-idx (max 0 (1- (length inv-plan)))))
       (refresh-inv-list)
       (load-sel-editor)
       (setq min-r 1e30 max-r -1e30 i 0)
       (while (< i (length inv-plan))
         (setq it (nth i inv-plan) kw (nth 1 it) info (slice-dc-info i) kwp (cadr info))
         (if (> kw 1e-4)
           (progn
             (setq r (/ kwp kw))
             (if (< r min-r) (setq min-r r))
             (if (> r max-r) (setq max-r r))
           )
         )
         (setq i (1+ i))
       )
       (setq spread-str (if (< min-r 1e20) (rtos (- max-r min-r) 2 2) "0.00")
             cap-tip    (if capped-p
                          (strcat " [提示: 受单台最多串=" (itoa cur-max-str) "限制，设为0可更均衡]")
                          ""))
       (if (not has-safety-warn)
         (set_tile "str_status"
           (strcat "已按清单各台容量分配组件(跨机微调±2块)：容配比极差 "
                   spread-str "，余量 " (itoa (length rem-mods)) " 块。" cap-tip))
       )
      )
      (T
       ;; 模式 1: 严格保持全站统一每串块数，按容量比例均衡分配全部组串
       (recompute-strings)
       (setq inv-plan (pv:allocate-strings-by-cap inv-plan all-strs cur-max-str)
             capped-p nil)
       (if (> cur-max-str 0)
         (foreach it inv-plan
           (if (>= (nth 2 it) cur-max-str) (setq capped-p T))
         )
       )
       (if (>= cur-idx (length inv-plan)) (setq cur-idx (max 0 (1- (length inv-plan)))))
       (refresh-inv-list)
       (load-sel-editor)
       (setq cap-tip (if capped-p
                       (strcat " [提示: 受单台最多串=" (itoa cur-max-str) "限制，设为0可更均衡]")
                       ""))
       (if (not has-safety-warn)
         (set_tile "str_status"
           (strcat "已按清单各台容量分配全部 " (itoa (length all-strs))
                   " 串(统一每串 " (itoa cur-str-n) " 块)。" cap-tip))
       )
      )
    )
  )

  ;; 点击确定前校验
  (defun on-ok (/ tot-str assigned zero-inv bad-kw it vpre)
    (setq tot-str  (length all-strs)
          assigned 0
          zero-inv nil
          bad-kw   nil)
    (foreach it inv-plan
      (setq assigned (+ assigned (nth 2 it)))
      (if (<= (nth 2 it) 0) (setq zero-inv (nth 0 it)))
      (if (<= (nth 1 it) 0.0) (setq bad-kw (nth 0 it)))
    )
    (setq vpre (pv:trim (get_tile "ed_str_pre")))
    (if (> (strlen vpre) 0) (setq cur-str-pre vpre))
    (cond
      ((= tot-str 0)
       (set_tile "str_status" "【提示】当前没有有效组串，请减小「每串块数」或勾选「余量单独成串」。"))
      ((null inv-plan)
       (set_tile "str_status" "【提示】请先配置至少 1 台逆变器。"))
      (bad-kw
       (set_tile "str_status" (strcat "【提示】逆变器 " bad-kw " 的功率必须大于 0 kW。")))
      (zero-inv
       (set_tile "str_status" (strcat "【提示】逆变器 " zero-inv " 分配串数为 0，请删除该台或点击「按容量配组件」。")))
      ((/= assigned tot-str)
       (set_tile "str_status"
         (strcat "【提示】已分配 " (itoa assigned) " 串，与实际总组串 " (itoa tot-str)
                 " 串不一致！请调整串数或点击「按容量配组件」/「自动选型重算」。")))
      (T
       (setq *PV-MOD-WP*             cur-wp
             *PV-STR-N*              cur-str-n
             *PV-STR-MODE*           cur-mode
             *PV-STR-CORNER*         cur-corner
             *PV-DC-AC-RATIO*        cur-dcac
             *PV-INV-MAX-STR*        cur-max-str
             *PV-INV-PREF-KW*        cur-main-kw
             *PV-INV-TUNE-LEN*       cur-tune-len
             *PV-HR-MODE*            cur-hr-mode
             *PV-STR-PRE*            cur-str-pre
             *PV-INV-PLACE*          cur-place-inv
             *PV-SHOW-HOMERUN*       cur-show-hr
             *PV-INV-DIR*            cur-inv-dir
             *PV-INV-AUTO-ALIGN*     cur-inv-auto
             *PV-CLEAR-STR-IN-AREA*  cur-clear-str
             *PV-DRAW-AREA-NOTE*     cur-area-note)
       (done_dialog 1)
      )
    )
  )

  (defun find-sz-idx (code)
    (cond ((= code "S") 0) ((= code "L") 2) (T 1))
  )

  ;; -------------------- 初始化面板数据 --------------------
  (setq cur-wp        *PV-MOD-WP*
        cur-str-n     *PV-STR-N*
        cur-mode      *PV-STR-MODE*
        cur-corner    *PV-STR-CORNER*
        cur-keep-rem  nil
        cur-main-kw   *PV-INV-PREF-KW*
        cur-dcac      *PV-DC-AC-RATIO*
        cur-max-str   *PV-INV-MAX-STR*
        cur-tune-len  *PV-INV-TUNE-LEN*
        cur-inv-start (if (and init-inv-start (> (strlen init-inv-start) 0)) init-inv-start *PV-INV-NAME*)
        cur-hr-mode   *PV-HR-MODE*
        cur-str-pre   *PV-STR-PRE*
        cur-place-inv *PV-INV-PLACE*
        cur-show-hr   *PV-SHOW-HOMERUN*
        cur-inv-dir   *PV-INV-DIR*
        cur-inv-auto  *PV-INV-AUTO-ALIGN*
        ;; 重排前清除本区域已有逆变器及接线：每次打开面板始终默认勾选
        cur-clear-str T
        cur-area-note *PV-DRAW-AREA-NOTE*
        want-calc-tbl nil
        cross-cnt     0
        chosen-corner "NW"
        opt-str-cnt   0
        cur-idx       0
        dlg-res       2

        sz-codes      '("S" "M" "L")
        sz-labels     '("紧凑 (小屏笔记本)" "标准 (默认)" "宽屏 (大显示器)")
        mode-codes    '("S" "U" "Z")
        mode-labels   '("蛇形往复 (S)" "双排U形回线 (U)" "逐行同向 (Z)")
        corner-codes  '("AUTO" "NW" "NE" "SW" "SE")
        corner-labels '("自动优选(最少折回)" "西北(左上)" "东北(右上)" "西南(左下)" "东南(右下)")
        inv-dir-codes '("H" "V")
        inv-dir-labels '("横向并排(东西向)" "竖向并排(南北向)")
        hr-mode-codes '("D" "S")
        hr-mode-labels '("正负双线沿通道 (默认)" "单线示意 (简洁)")
        main-kw-vals  '(0.0 20.0 30.0 40.0 50.0 60.0 75.0 80.0 100.0 110.0 125.0 150.0 175.0 225.0 300.0 320.0)
        main-kw-labels (cons "自动选档"
                         (mapcar '(lambda (v) (strcat (pv:fmt-kw v) " kW")) (cdr main-kw-vals)))
        sel-kw-vals   (mapcar 'car *PV-INV-CATALOG*)
        sel-kw-labels (append (mapcar '(lambda (v) (strcat (pv:fmt-kw v) " kW")) sel-kw-vals)
                              '("自定义"))
        id-mode-codes '("I" "G")
        id-mode-labels '("按逆变器独立编号 (如1#INV-01)" "全局连续递增 (如PV1-01)"))

  ;; 初始切分组串；若不足一整串则默认勾选余量单独成串以便直接预览
  (recompute-strings)
  (if (and (= (length all-strs) 0) (> (length rem-mods) 0))
    (progn
      (setq cur-keep-rem T)
      (recompute-strings)
    )
  )
  (setq inv-plan    (pv:auto-size-inverters all-strs cur-wp cur-dcac cur-max-str cur-main-kw cur-inv-start)
        cur-id-mode (if (> (length inv-plan) 1) "I" "G")
        dcl-id      (pv:load-dcl))

  (if (< dcl-id 0)
    (progn
      (princ "\n[错误] 无法加载 PVDesignHelper.dcl 面板文件。")
      nil
    )
    (progn
      ;; 非嵌套循环：dlg-res = 2 切换窗口尺寸重开，dlg-res = 3 切入详细电缆计算书子面板后再平滑返回
      (while (or (= dlg-res 2) (= dlg-res 3))
        (if (= dlg-res 3)
          (progn
            (setq calc-res (pv:show-cable-calc-dialog "TRIAL" (list all-strs inv-plan cur-id-mode) mod-dx mod-dy nil))
            (if (= calc-res "CAD_TABLE")
              (setq want-calc-tbl T)
            )
            (setq dlg-res 2)
          )
        )
        (if (new_dialog (pv:dlg-name-for-size "pv_string_dlg" *PV-DLG-SIZE*) dcl-id)
          (progn
            ;; 填充下拉框
            (start_list "pop_dlg_size" 3)
            (foreach lb sz-labels (add_list lb))
            (end_list)
            (set_tile "pop_dlg_size" (itoa (find-sz-idx *PV-DLG-SIZE*)))

            (start_list "pop_str_mode" 3)
            (foreach lb mode-labels (add_list lb))
            (end_list)
            (set_tile "pop_str_mode" (itoa (find-idx-str mode-codes cur-mode)))

            (start_list "pop_str_corner" 3)
            (foreach lb corner-labels (add_list lb))
            (end_list)
            (set_tile "pop_str_corner" (itoa (find-idx-str corner-codes cur-corner)))

            (start_list "pop_main_kw" 3)
            (foreach lb main-kw-labels (add_list lb))
            (end_list)
            (set_tile "pop_main_kw"
              (itoa (if (find-idx-real main-kw-vals cur-main-kw)
                      (find-idx-real main-kw-vals cur-main-kw) 0)))

            (start_list "pop_sel_kw" 3)
            (foreach lb sel-kw-labels (add_list lb))
            (end_list)

            (start_list "pop_id_mode" 3)
            (foreach lb id-mode-labels (add_list lb))
            (end_list)
            (set_tile "pop_id_mode" (itoa (find-idx-str id-mode-codes cur-id-mode)))

            (start_list "pop_inv_dir" 3)
            (foreach lb inv-dir-labels (add_list lb))
            (end_list)
            (set_tile "pop_inv_dir" (itoa (find-idx-str inv-dir-codes cur-inv-dir)))

            (start_list "pop_hr_mode" 3)
            (foreach lb hr-mode-labels (add_list lb))
            (end_list)
            (set_tile "pop_hr_mode" (itoa (find-idx-str hr-mode-codes cur-hr-mode)))

            ;; 填充初始数值
            (set_tile "ed_str_wp"    (rtos cur-wp 2 0))
            (set_tile "ed_str_n"     (itoa cur-str-n))
            (set_tile "tg_keep_rem"  (if cur-keep-rem "1" "0"))
            (set_tile "ed_dcac"      (rtos cur-dcac 2 2))
            (set_tile "ed_max_str"   (itoa cur-max-str))
            (set_tile "ed_inv_start" cur-inv-start)
            (set_tile "tg_tune_len"  (if cur-tune-len "1" "0"))
            (set_tile "ed_str_pre"   cur-str-pre)
            (set_tile "tg_place_inv" (if cur-place-inv "1" "0"))
            (set_tile "tg_show_hr"   (if cur-show-hr "1" "0"))
            (set_tile "tg_inv_auto"  (if cur-inv-auto "1" "0"))
            (set_tile "tg_clear_str" (if cur-clear-str "1" "0"))
            (set_tile "tg_area_note" (if cur-area-note "1" "0"))
            (mode_tile "ed_str_pre"  (if (= cur-id-mode "G") 0 1))
            (sync-inv-opt-states)

            (refresh-inv-list)
            (load-sel-editor)
            (if want-calc-tbl
              (set_tile "str_status" "已保存电缆参数：本次生成接线后将自动提示插入基于实测路径的 CAD 计算书表格。")
              (if (and (not has-safety-warn) pre-scan)
                (progn
                  (setq pre-str-c (nth 0 pre-scan)
                        pre-hr-c  (nth 1 pre-scan)
                        pre-inv-c (nth 2 pre-scan))
                  (if (> (+ pre-str-c pre-hr-c pre-inv-c) 0)
                    (set_tile "str_status"
                      (strcat "预检: 本区检测到旧组串 " (itoa pre-str-c) " 串 / 汇流线 " (itoa pre-hr-c)
                              " 条 / 逆变器 " (itoa pre-inv-c) " 台，已默认打勾【清除旧逆变器及接线】。"))
                  )
                )
              )
            )

            ;; 绑定回调
            (action_tile "pop_dlg_size"   "(setq *PV-DLG-SIZE* (nth (atoi $value) sz-codes)) (done_dialog 2)")
            (action_tile "btn_sz_down"    "(setq *PV-DLG-SIZE* (pv:size-step *PV-DLG-SIZE* -1)) (done_dialog 2)")
            (action_tile "btn_sz_up"      "(setq *PV-DLG-SIZE* (pv:size-step *PV-DLG-SIZE* 1)) (done_dialog 2)")
            (action_tile "ed_str_wp"      "(on-top-param-change)")
            (action_tile "ed_str_n"       "(on-top-param-change)")
            (action_tile "pop_str_mode"   "(setq cur-mode (nth (atoi $value) mode-codes)) (on-top-param-change)")
            (action_tile "pop_str_corner" "(setq cur-corner (nth (atoi $value) corner-codes)) (on-top-param-change)")
            (action_tile "tg_keep_rem"    "(setq cur-keep-rem (= $value \"1\")) (on-top-param-change) (refresh-str-opts)")
            (action_tile "pop_main_kw"  "(setq cur-main-kw (nth (atoi $value) main-kw-vals)) (on-top-param-change)")
            (action_tile "ed_dcac"      "(on-top-param-change)")
            (action_tile "ed_max_str"   "(on-top-param-change)")
            (action_tile "ed_inv_start"  "(on-inv-start-change)")
            (action_tile "tg_tune_len"   "(setq cur-tune-len (= $value \"1\")) (on-cap-alloc)")

            (action_tile "inv_list"      "(setq cur-idx (atoi $value)) (load-sel-editor)")
            (action_tile "btn_auto_inv"  "(on-top-param-change)")
            (action_tile "btn_cap_alloc" "(on-cap-alloc)")
            (action_tile "btn_add_inv"   "(on-add-inv)")
            (action_tile "btn_del_inv"   "(on-del-inv)")

            (action_tile "pop_sel_kw"
              "(if (< (atoi $value) (length sel-kw-vals)) (progn (set_tile \"ed_sel_kw\" (pv:fmt-kw (nth (atoi $value) sel-kw-vals))) (apply-sel-editor)))"
            )
            (action_tile "ed_sel_name"   "(apply-sel-editor)")
            (action_tile "ed_sel_kw"     "(apply-sel-editor)")
            (action_tile "ed_sel_str"    "(apply-sel-editor)")
            (action_tile "btn_apply_inv" "(apply-sel-editor)")
            (action_tile "btn_fit_kw"    "(on-fit-kw)")
            (action_tile "btn_cab_calc"  "(setq cur-str-pre (pv:trim (get_tile \"ed_str_pre\"))) (done_dialog 3)")

            (action_tile "pop_id_mode"
              "(setq cur-id-mode (nth (atoi $value) id-mode-codes)) (mode_tile \"ed_str_pre\" (if (= cur-id-mode \"G\") 0 1))"
            )
            (action_tile "pop_hr_mode"  "(setq cur-hr-mode (nth (atoi $value) hr-mode-codes)) (sync-inv-opt-states)")
            (action_tile "tg_place_inv" "(setq cur-place-inv (= $value \"1\")) (sync-inv-opt-states)")
            (action_tile "tg_show_hr"   "(setq cur-show-hr (= $value \"1\")) (sync-inv-opt-states)")
            (action_tile "pop_inv_dir"  "(setq cur-inv-dir (nth (atoi $value) inv-dir-codes))")
            (action_tile "tg_inv_auto"  "(setq cur-inv-auto (= $value \"1\")) (refresh-str-opts)")
            (action_tile "tg_clear_str" "(setq cur-clear-str (= $value \"1\")) (refresh-str-opts)")
            (action_tile "tg_area_note" "(setq cur-area-note (= $value \"1\")) (refresh-str-opts)")
            (action_tile "btn_ok"       "(on-ok)")
            (action_tile "btn_cancel"   "(done_dialog 0)")

            (setq dlg-res (start_dialog))
          )
          (progn
            (princ "\n[错误] 初始化组串接线面板 pv_string_dlg 失败。")
            (setq dlg-res 0)
          )
        )
      )
      (unload_dialog dcl-id)
      (if (= dlg-res 1)
        (list all-strs rem-mods inv-plan cur-id-mode
              cur-place-inv cur-show-hr cur-inv-dir cur-inv-auto
              cur-clear-str cur-area-note cross-cnt chosen-corner opt-str-cnt cur-hr-mode want-calc-tbl)
        nil
      )
    )
  )
)


;;; ============================================================================
;;; 逆变器手动点选辅助：持久临时定位标记（缩放/平移不消失）与位置即时校核
;;; ============================================================================

;; 安全删除实体名称列表
(defun pv:erase-ents (elst / e)
  (foreach e elst
    (if (and e (entget e))
      (entdel e)
    )
  )
)

;; 在点选位置创建真实临时 CAD 标记（洋红色靶环 + 十字准星 + 序号功率文字），放大/平移视图不消失
;; 返回创建的图元 ename 列表，便于单步撤销 (U) 或结束后统一清理
(defun pv:draw-inv-pick-marker (pt inv-name inv-kw idx mark-r
                                / x y r1 r2 arm th lbl-pt lbl ents e)
  (setq x      (car pt)
        y      (cadr pt)
        r1     (* 1.50 mark-r)
        r2     (* 0.42 mark-r)
        arm    (* 2.20 mark-r)
        th     (* 1.15 mark-r)
        lbl-pt (list x (+ y (* 2.65 mark-r)) 0.0)
        lbl    (strcat "[" (itoa idx) "] " inv-name " (" (pv:fmt-kw inv-kw) "kW)")
        ents   nil)

  ;; 外圆靶环
  (setq e (entmakex
            (list '(0 . "CIRCLE")
                  '(100 . "AcDbEntity")
                  '(8 . "PV_INVERTER")
                  '(62 . 6)
                  '(100 . "AcDbCircle")
                  (cons 10 (list x y 0.0))
                  (cons 40 r1))))
  (if e (setq ents (cons e ents)))

  ;; 内中心圆
  (setq e (entmakex
            (list '(0 . "CIRCLE")
                  '(100 . "AcDbEntity")
                  '(8 . "PV_INVERTER")
                  '(62 . 6)
                  '(100 . "AcDbCircle")
                  (cons 10 (list x y 0.0))
                  (cons 40 r2))))
  (if e (setq ents (cons e ents)))

  ;; 十字准星（水平 + 竖直）
  (setq e (entmakex
            (list '(0 . "LINE")
                  '(100 . "AcDbEntity")
                  '(8 . "PV_INVERTER")
                  '(62 . 6)
                  '(100 . "AcDbLine")
                  (cons 10 (list (- x arm) y 0.0))
                  (cons 11 (list (+ x arm) y 0.0)))))
  (if e (setq ents (cons e ents)))

  (setq e (entmakex
            (list '(0 . "LINE")
                  '(100 . "AcDbEntity")
                  '(8 . "PV_INVERTER")
                  '(62 . 6)
                  '(100 . "AcDbLine")
                  (cons 10 (list x (- y arm) 0.0))
                  (cons 11 (list x (+ y arm) 0.0)))))
  (if e (setq ents (cons e ents)))

  ;; 顶部居中序号与编号标注
  (setq e (entmakex
            (list '(0 . "TEXT")
                  '(100 . "AcDbEntity")
                  '(8 . "PV_INVERTER")
                  '(62 . 6)
                  '(100 . "AcDbText")
                  (cons 10 lbl-pt)
                  (cons 40 th)
                  (cons 1 lbl)
                  '(50 . 0.0)
                  '(72 . 1)
                  (cons 11 lbl-pt)
                  '(100 . "AcDbText")
                  '(73 . 2))))
  (if e (setq ents (cons e ents)))
  ents
)

;; 点选逆变器位置即时校核：输出与上一台间距，并提醒是否压盖组件或位于光伏边界外（不阻断）
(defun pv:check-inv-pick-pos (pt-w prev-pt-w inv-name inv-kw ang mod-dx mod-dy mod-lpts bound-lpts allow-undo-p
                              / pt-l out-bnd-p on-mod-p mp dist-s warn-list w msg)
  (setq pt-l      (pv:w2l pt-w ang)
        out-bnd-p (and bound-lpts (not (pv:pt-in-poly-p pt-l bound-lpts)))
        on-mod-p  nil
        dist-s    "")
  (foreach mp mod-lpts
    (if (and (not on-mod-p)
             (<= (abs (- (car pt-l) (car mp))) (* 0.52 mod-dx))
             (<= (abs (- (cadr pt-l) (cadr mp))) (* 0.52 mod-dy)))
      (setq on-mod-p T)
    )
  )
  (if prev-pt-w
    (setq dist-s
      (strcat " [距上一台 "
              (rtos (/ (distance (list (car pt-w) (cadr pt-w))
                                 (list (car prev-pt-w) (cadr prev-pt-w)))
                       1000.0)
                    2 2)
              "m]"))
  )
  (princ (strcat " -> 已标记 " inv-name " (" (pv:fmt-kw inv-kw) "kW)" dist-s))
  (setq warn-list nil)
  (if on-mod-p  (setq warn-list (cons "压盖光伏组件" warn-list)))
  (if out-bnd-p (setq warn-list (cons "位于光伏边界外" warn-list)))
  (if warn-list
    (progn
      (setq msg "")
      (foreach w (reverse warn-list)
        (setq msg (if (= msg "") w (strcat msg "且" w)))
      )
      (princ (strcat "\n  [位置提醒] " inv-name " " msg
                     (if allow-undo-p "，可继续点选或输入 U 撤销重选。" "（已按点选位置布置）。")))
    )
  )
)


;;; ============================================================================
;;; 命令 2: PVSTRING — 主角优选+单串纠偏、横/竖并排逆变器、可控汇流线显隐
;;; ============================================================================
(defun c:PVSTRING (/ *error* old-cmdecho undo-started
                     ss n i blk-list first-blk ang msize mod-dx mod-dy mod-min row-tol
                     rows mod-lpts mod-bb bound-lpts route-poly bpad aisles aisle-us aisle-vs aisle-u-hw aisle-v-hw
                     chan-net chan-us chan-vs chan-u-hw chan-v-hw mod-slabs
                     existing-inv init-inv-start pre-scan pre-str-c pre-hr-c pre-inv-c
                     dlg-out all-strs rem-mods inv-plan id-mode
                     place-inv-p show-hr-p inv-dir inv-auto-p clear-str-p area-note-p hr-mode want-calc-tbl
                     cross-cnt chosen-corner opt-str-cnt
                     inv-groups inv-cnt parsed-id parsed-inv xd-inv xd-cab
                     inv-pts inv-pt prev-inv-l prev-inv-w base-du base-dv step-du step-dv
                     temp-mark-stacks grp-marks cand-l k cur-grp grp-n cur-plan cur-inv-name cur-inv-kw
                     line-w mark-r txt-h cleared-cnt
                     global-s-idx local-s-idx smods pts lyr sid lbl-str
                     p-start p-end p-mid start-l end-l p-plus p-minus
                     slot b-off off-pos off-neg max-req-half t-u-pos t-u-neg term-pos term-neg
                     res-pos res-neg c-pos c-neg route-pos route-neg best-route route-w
                     all-hr-routes fb-cnt comp-ok-cnt comp-tot-cnt max-cables tray-info actual-calc-items calc-ins-pt calc-params
                     str-slabs-all cur-other-slabs flat-s-idx ortho-res str-cross-other-cnt str-cross-sids s-row s-it g-s s-has-jump s-prev s-cur
                     orient-opt-cnt orient-saved-m d-before d-after p-old-s
                     jinfo jump-len-m jump-cnt ded-pos-m ded-neg-m
                     plan-pos-m plan-neg-m lead-pos-m lead-neg-m lead-tot-m
                     vdrop-pct max-vdrop inv-max-vd over-vd-list vd-item v6-pct
                     inv-l lbl-pt1 lbl-pt2 lbl-pt3
                     inv-rad inv-draw-items placed-lbl-boxes lbl-res pending-str-lbls pending-pol-marks
                     mid-ents top-ents sl-it pm-it inv-it inv-ent-c inv-ent-t callout-res ov-res mid-ss top-ss de
                     wired-mods inv-mod-cnt inv-jump-m inv-lead-m inv-first-sid inv-last-sid
                     inv-reports total-jump-m total-lead-m total-ac-kw total-dc-kwp rep inv-kwp anchor-l)

  (defun *error* (msg)
    (while (> (getvar "CMDACTIVE") 0) (command))
    (if temp-mark-stacks
      (progn
        (foreach grp-marks temp-mark-stacks
          (pv:erase-ents grp-marks)
        )
        (setq temp-mark-stacks nil)
      )
    )
    (if undo-started (pv:end-undo))
    (if old-cmdecho (setvar "CMDECHO" old-cmdecho))
    (if (and msg (not (member msg '("Function cancelled" "quit / exit abort"))))
      (princ (strcat "\n[错误] " msg))
      (princ "\n组串接线已取消。")
    )
    (princ)
  )

  (setq old-cmdecho (getvar "CMDECHO") undo-started nil temp-mark-stacks nil)
  (pv:init-layers)
  (princ "\n=== 光伏自动组串接线与逆变器功率配置 (PVSTRING) ===")
  (princ "\n请框选需要组串的光伏组件块 (INSERT): ")

  (setq ss (ssget '((0 . "INSERT"))))
  (if (not ss)
    (princ "\n未选择任何组件块，命令结束。")
    (progn
      (setq n (sslength ss) i 0 blk-list nil)
      (while (< i n)
        (setq blk-list (cons (ssname ss i) blk-list)
              i (1+ i))
      )
      (setq blk-list  (reverse blk-list)
            first-blk (car blk-list)
            ang       (if (assoc 50 (entget first-blk)) (cdr (assoc 50 (entget first-blk))) 0.0)
            msize     (pv:estimate-mod-size first-blk)
            mod-dx    (car msize)
            mod-dy    (cadr msize)
            mod-min   (min mod-dx mod-dy)
            row-tol   (* 0.45 mod-dy)
            line-w    (max 40.0 (* 0.065 mod-min))
            mark-r    (max 90.0 (* 0.14  mod-min))
            txt-h     (max 180.0 (* 0.28 mod-min)))

      (princ (strcat "\n共选中 " (itoa n) " 块光伏组件 (基准角 " (rtos (* ang (/ 180.0 pi)) 2 1) "°)。"))

      ;; 1. 归行、单遍复用组件坐标（免重复 entget）、识别区域边界与通道中心线
      (setq rows       (pv:group-modules-to-rows blk-list ang row-tol)
            bound-lpts (pv:find-enclosing-boundary blk-list ang)
            aisles     (pv:detect-aisles rows mod-dx mod-dy)
            aisle-us   (nth 0 aisles)
            aisle-vs   (nth 1 aisles)
            aisle-u-hw (nth 2 aisles)
            aisle-v-hw (nth 3 aisles)
            mod-lpts   nil)
      (foreach s-row rows
        (foreach s-it s-row
          (setq mod-lpts (cons (list (nth 3 s-it) (nth 4 s-it)) mod-lpts))
        )
      )
      (setq mod-bb (pv:pts-bbox mod-lpts))

      (if bound-lpts
        (progn
          (setq route-poly bound-lpts)
          (princ "\n[区域约束] 已自动识别包裹本组组件的 PV_BOUNDARY 边界，汇流线将严格限制在区域内。")
        )
        (progn
          ;; 若图上未绘制 PV_BOUNDARY，以组件外包盒作为汇流区域约束
          (setq bpad (max 300.0 (* 0.6 mod-min))
                route-poly (list (list (- (nth 0 mod-bb) bpad) (- (nth 2 mod-bb) bpad))
                                 (list (+ (nth 1 mod-bb) bpad) (- (nth 2 mod-bb) bpad))
                                 (list (+ (nth 1 mod-bb) bpad) (+ (nth 3 mod-bb) bpad))
                                 (list (- (nth 0 mod-bb) bpad) (+ (nth 3 mod-bb) bpad))))
        )
      )
      (setq mod-slabs (pv:build-mod-slabs rows mod-dx mod-dy))

      ;; 单遍预检本区已有旧组串/汇流线/逆变器与原起始编号（省去全图重复扫描）
      (setq pre-scan       (pv:scan-existing-in-area bound-lpts mod-bb ang mod-min)
            pre-str-c      (nth 0 pre-scan)
            pre-hr-c       (nth 1 pre-scan)
            pre-inv-c      (nth 2 pre-scan)
            existing-inv   (nth 3 pre-scan)
            init-inv-start (if existing-inv existing-inv *PV-INV-NAME*))
      (if (> (+ pre-str-c pre-hr-c pre-inv-c) 0)
        (princ (strcat "\n[预检] 本区检测到已有旧组串 " (itoa pre-str-c) " 串 / 汇流线 " (itoa pre-hr-c)
                       " 条 / 逆变器 " (itoa pre-inv-c) " 台，面板将默认勾选【重排前清除本区旧逆变器及接线】。"))
      )
      (if existing-inv
        (princ (strcat "\n[编号沿用] 自动沿用本区原起始逆变器编号: " existing-inv))
      )

      (setq dlg-out (pv:show-string-dialog rows n mod-dx mod-dy init-inv-start pre-scan))

      (if (not dlg-out)
        (princ "\n已取消组串与逆变器配置。")
        (progn
          (setq all-strs      (nth 0 dlg-out)
                rem-mods      (nth 1 dlg-out)
                inv-plan      (nth 2 dlg-out)
                id-mode       (nth 3 dlg-out)
                place-inv-p   (nth 4 dlg-out)
                show-hr-p     (nth 5 dlg-out)
                inv-dir       (nth 6 dlg-out)
                inv-auto-p    (nth 7 dlg-out)
                clear-str-p   (nth 8 dlg-out)
                area-note-p   (nth 9 dlg-out)
                cross-cnt     (nth 10 dlg-out)
                chosen-corner (nth 11 dlg-out)
                opt-str-cnt   (nth 12 dlg-out)
                hr-mode       (if (nth 13 dlg-out) (nth 13 dlg-out) *PV-HR-MODE*)
                want-calc-tbl (nth 14 dlg-out)
                inv-groups    (pv:slice-strings-by-plan all-strs inv-plan)
                inv-cnt       (length inv-plan)
                parsed-id     (if (= id-mode "G") (pv:parse-id *PV-STR-PRE*) nil)
                chan-net      (pv:build-channel-net aisle-us aisle-vs aisle-u-hw aisle-v-hw mod-bb mod-dx mod-dy route-poly)
                chan-us       (nth 0 chan-net)
                chan-vs       (nth 1 chan-net)
                chan-u-hw     (nth 2 chan-net)
                chan-v-hw     (nth 3 chan-net))
          ;; 同步刷新汇流线图层色号与负极虚线型（反映子面板最新设置）
          (pv:init-layers)

          ;; 命令行回显所有勾选开关状态，一目了然
          (princ (strcat "\n[开关] "
                         (if place-inv-p "[√]布置逆变器" "[ ]布置逆变器") "  "
                         (cond ((not place-inv-p) "[×]汇流线")
                               ((not show-hr-p)   "[ ]汇流线(不绘)")
                               ((= hr-mode "D")   "[√]正负双线沿通道(PV_DC_POS/NEG)")
                               (T                 "[√]单线示意(PV_INVERTER_LINE)")) "  "
                         (cond ((not place-inv-p) "[×]自动排齐")
                               (inv-auto-p        "[√]自动排齐")
                               (T                 "[ ]自动排齐")) "  "
                         (if clear-str-p "[√]清除旧接线" "[ ]清除旧接线") "  "
                         (if area-note-p "[√]概览框"     "[ ]概览框")))

          ;; 2. 可选：布置各台逆变器安装位置（支持持久临时定位标记、输入 U 撤销重选、横/竖并排与自动排齐）
          (setq inv-pts nil)
          (if (and place-inv-p (> inv-cnt 0))
            (progn
              (setq k 0 prev-inv-l nil prev-inv-w nil temp-mark-stacks nil
                    base-du (if (= inv-dir "H") (* 7.2 mark-r) 0.0)
                    base-dv (if (= inv-dir "V") (- (* 7.2 mark-r)) 0.0)
                    step-du base-du
                    step-dv base-dv)
              (while (< k inv-cnt)
                (setq cur-plan     (nth k inv-plan)
                      cur-inv-name (nth 0 cur-plan)
                      cur-inv-kw   (nth 1 cur-plan)
                      cur-grp      (nth k inv-groups))
                (cond
                  ((= k 0)
                   (setq inv-pt (getpoint (strcat "\n请点选第 1 台逆变器 (" cur-inv-name ", "
                                                  (pv:fmt-kw cur-inv-kw) "kW, "
                                                  (itoa (length cur-grp)) "串) 安装位置 (回车跳过布置逆变器): ")))
                   (if inv-pt
                     (progn
                       (setq inv-pt     (trans inv-pt 1 0)
                             prev-inv-w inv-pt
                             prev-inv-l (pv:w2l inv-pt ang)
                             inv-pts    (cons inv-pt inv-pts)
                             step-du    base-du
                             step-dv    base-dv)
                       ;; 手动逐台点选多台时，立即绘制真实临时定位标记（缩放/平移不消失）
                       (if (and (> inv-cnt 1) (not inv-auto-p))
                         (setq temp-mark-stacks
                           (cons (pv:draw-inv-pick-marker inv-pt cur-inv-name cur-inv-kw 1 mark-r)
                                 temp-mark-stacks))
                       )
                       (pv:check-inv-pick-pos inv-pt nil cur-inv-name cur-inv-kw ang mod-dx mod-dy mod-lpts bound-lpts
                                              (and (> inv-cnt 1) (not inv-auto-p)))
                       ;; 预先检查选定并排方向是否会立即越出边界，若会越界且反方向在界内则自动反向
                       (if (and (> inv-cnt 1) bound-lpts)
                         (if (and (not (pv:pt-in-poly-p (list (+ (car prev-inv-l) step-du) (+ (cadr prev-inv-l) step-dv)) bound-lpts))
                                  (pv:pt-in-poly-p (list (- (car prev-inv-l) step-du) (- (cadr prev-inv-l) step-dv)) bound-lpts))
                           (setq step-du (- step-du) step-dv (- step-dv))
                         )
                       )
                       (setq k (1+ k))
                     )
                     (setq inv-pts nil k inv-cnt)
                   )
                  )
                  ;; 勾选“点第1台后其余自动排齐”，直接按横向或竖向一次排完
                  ((and inv-auto-p prev-inv-l)
                   (setq cand-l (list (+ (car prev-inv-l) step-du) (+ (cadr prev-inv-l) step-dv)))
                   (if (and bound-lpts (not (pv:pt-in-poly-p cand-l bound-lpts))
                            (pv:pt-in-poly-p (list (- (car prev-inv-l) step-du) (- (cadr prev-inv-l) step-dv)) bound-lpts))
                     (setq step-du (- step-du) step-dv (- step-dv)
                           cand-l  (list (+ (car prev-inv-l) step-du) (+ (cadr prev-inv-l) step-dv)))
                   )
                   (setq prev-inv-l cand-l
                         inv-pt     (pv:l2w prev-inv-l ang)
                         prev-inv-w inv-pt
                         inv-pts    (cons inv-pt inv-pts)
                         k          (1+ k))
                  )
                  ;; 未勾选一键排齐时，逐台点选；实时做持久标记，支持输入 U 撤销上一台，直接回车按选定横/竖方向顺排
                  (T
                   (initget "Undo")
                   (setq inv-pt (getpoint (strcat "\n请点选第 " (itoa (1+ k)) " 台逆变器 (" cur-inv-name ", "
                                                  (pv:fmt-kw cur-inv-kw) "kW, "
                                                  (itoa (length cur-grp)) "串) 位置 [撤销上一台(U)] (回车按"
                                                  (if (= inv-dir "H") "横向" "竖向") "并排): ")))
                   (cond
                     ((= inv-pt "Undo")
                      (if inv-pts
                        (progn
                          (setq inv-pts (cdr inv-pts)
                                k       (1- k))
                          (if temp-mark-stacks
                            (progn
                              (pv:erase-ents (car temp-mark-stacks))
                              (setq temp-mark-stacks (cdr temp-mark-stacks))
                            )
                          )
                          (if inv-pts
                            (setq prev-inv-w (car inv-pts)
                                  prev-inv-l (pv:w2l prev-inv-w ang))
                            (setq prev-inv-w nil
                                  prev-inv-l nil)
                          )
                          (princ (strcat "\n[撤销] 已撤回第 " (itoa (1+ k)) " 台逆变器临时标记，请重新点选。"))
                        )
                      )
                     )
                     (inv-pt
                      (setq inv-pt (trans inv-pt 1 0))
                      (setq temp-mark-stacks
                        (cons (pv:draw-inv-pick-marker inv-pt cur-inv-name cur-inv-kw (1+ k) mark-r)
                              temp-mark-stacks))
                      (pv:check-inv-pick-pos inv-pt prev-inv-w cur-inv-name cur-inv-kw ang mod-dx mod-dy mod-lpts bound-lpts T)
                      (setq prev-inv-w inv-pt
                            prev-inv-l (pv:w2l inv-pt ang)
                            inv-pts    (cons inv-pt inv-pts)
                            k          (1+ k))
                     )
                     (T
                      (setq cand-l (list (+ (car prev-inv-l) step-du) (+ (cadr prev-inv-l) step-dv)))
                      (if (and bound-lpts (not (pv:pt-in-poly-p cand-l bound-lpts))
                               (pv:pt-in-poly-p (list (- (car prev-inv-l) step-du) (- (cadr prev-inv-l) step-dv)) bound-lpts))
                        (setq step-du (- step-du) step-dv (- step-dv)
                              cand-l  (list (+ (car prev-inv-l) step-du) (+ (cadr prev-inv-l) step-dv)))
                      )
                      (setq prev-inv-l cand-l
                            inv-pt     (pv:l2w prev-inv-l ang))
                      (setq temp-mark-stacks
                        (cons (pv:draw-inv-pick-marker inv-pt cur-inv-name cur-inv-kw (1+ k) mark-r)
                              temp-mark-stacks))
                      (princ (strcat " -> 已按" (if (= inv-dir "H") "横向" "竖向") "并排"))
                      (pv:check-inv-pick-pos inv-pt prev-inv-w cur-inv-name cur-inv-kw ang mod-dx mod-dy mod-lpts bound-lpts T)
                      (setq prev-inv-w inv-pt
                            inv-pts    (cons inv-pt inv-pts)
                            k          (1+ k))
                     )
                   )
                  )
                )
              )
              ;; 全部点选完成后，在正式绘图与 UNDO 事务前统一清除临时定位标记
              (if temp-mark-stacks
                (progn
                  (foreach grp-marks temp-mark-stacks
                    (pv:erase-ents grp-marks)
                  )
                  (setq temp-mark-stacks nil)
                )
              )
              (if inv-pts
                (progn
                  (setq inv-pts (reverse inv-pts))
                  (if (and inv-auto-p (> (length inv-pts) 1))
                    (princ (strcat "\n[自动排齐] 已按" (if (= inv-dir "H") "横向(东西向)" "竖向(南北向)")
                                   "一次自动排齐全部 " (itoa (length inv-pts)) " 台逆变器。"))
                  )
                )
              )
            )
          )

          ;; 若已布置多台逆变器位置，按空间距离将各组串就近归属对应逆变器（兼容跨机不同串长时按空间片区重切，消除交叉汇流）
          (if (and inv-pts (> inv-cnt 1) (= (length inv-pts) inv-cnt))
            (progn
              (setq inv-groups (pv:assign-strings-spatially-smart rows mod-dx mod-dy all-strs inv-plan inv-pts ang *PV-STR-MODE* chosen-corner)
                    all-strs   (car inv-groups)
                    inv-groups (cadr inv-groups))
              (princ "\n[就近归属] 已按各台逆变器安装位置就近分配所属片区/组串，减少跨区交叉汇流。")
            )
          )

          ;; 3. 开始绘图事务：可选清理本区域旧逆变器与接线 + 绘制新组串、正交跳线、可控汇流线与标注
          (setvar "CMDECHO" 0)
          (pv:begin-undo)
          (setq undo-started      T
                cleared-cnt       0
                global-s-idx      0
                wired-mods        0
                total-jump-m      0.0
                total-lead-m      0.0
                total-ac-kw       0.0
                inv-reports       nil
                all-hr-routes     nil
                actual-calc-items nil
                fb-cnt              0
                comp-ok-cnt         0
                comp-tot-cnt        0
                str-cross-other-cnt 0
                str-cross-sids      nil
                orient-opt-cnt      0
                orient-saved-m      0.0
                inv-rad             (* mark-r 2.7)
                inv-draw-items      nil
                placed-lbl-boxes    nil
                pending-str-lbls    nil
                pending-pol-marks   nil
                mid-ents            nil
                top-ents            nil
                max-vdrop           0.0
                over-vd-list      nil
                ded-pos-m         (/ (max 0.0 (- *PV-CABLE-POS* (* 0.5 *PV-CABLE-BEND*))) 1000.0)
                ded-neg-m         (/ (max 0.0 (- *PV-CABLE-NEG* (* 0.5 *PV-CABLE-BEND*))) 1000.0)
                k                 0)

          (if clear-str-p
            (setq cleared-cnt (pv:clear-strings-in-area bound-lpts mod-bb ang mod-min mod-dy mark-r))
          )

          ;; 预先为每条组串生成精简矩形块列表（仅当某串存在跳接时用于避让其余串的组件，零多余开销）
          (setq str-slabs-all nil flat-s-idx 0)
          (foreach g-s inv-groups
            (foreach smods g-s
              (setq str-slabs-all (cons (cons flat-s-idx (pv:build-single-str-slabs smods mod-dx mod-dy)) str-slabs-all)
                    flat-s-idx    (1+ flat-s-idx))
            )
          )
          (setq str-slabs-all (reverse str-slabs-all))

          (while (< k inv-cnt)
            (setq cur-plan      (nth k inv-plan)
                  cur-inv-name  (nth 0 cur-plan)
                  cur-inv-kw    (nth 1 cur-plan)
                  cur-grp       (nth k inv-groups)
                  grp-n         (length cur-grp)
                  inv-pt        (if (and inv-pts (< k (length inv-pts))) (nth k inv-pts) nil)
                  inv-l         (if inv-pt (pv:w2l inv-pt ang) nil)
                  local-s-idx   0
                  inv-mod-cnt   0
                  inv-jump-m    0.0
                  inv-lead-m    0.0
                  inv-max-vd    0.0
                  inv-first-sid nil
                  inv-last-sid  nil
                  total-ac-kw   (+ total-ac-kw cur-inv-kw))

            ;; 记录逆变器绘制信息（推迟到所有组串线与汇流线绘完之后统一置顶绘制，彻底避免压字）
            (if inv-pt
              (setq inv-draw-items
                (cons (list cur-inv-name cur-inv-kw grp-n inv-pt inv-l) inv-draw-items))
            )

            (foreach smods cur-grp
              ;; 保形多角起串朝向调整（双排/多排翻转开口朝向逆变器 + 正极(+)贴近逆变器；单排按方案A保直连取近端）
              (if inv-l
                (progn
                  (setq p-old-s  (car smods)
                        d-before (+ (abs (- (nth 3 (car smods)) (car inv-l)))
                                    (abs (- (nth 4 (car smods)) (cadr inv-l)))
                                    (abs (- (nth 3 (last smods)) (car inv-l)))
                                    (abs (- (nth 4 (last smods)) (cadr inv-l))))
                        smods    (pv:orient-string-toward-inv smods inv-l mod-dx mod-dy)
                        d-after  (+ (abs (- (nth 3 (car smods)) (car inv-l)))
                                    (abs (- (nth 4 (car smods)) (cadr inv-l)))
                                    (abs (- (nth 3 (last smods)) (car inv-l)))
                                    (abs (- (nth 4 (last smods)) (cadr inv-l)))))
                  (if (or (not (equal (car smods) p-old-s)) (< (+ d-after 10.0) d-before))
                    (setq orient-opt-cnt (1+ orient-opt-cnt)
                          orient-saved-m (+ orient-saved-m (/ (max 0.0 (- d-before d-after)) 1000.0)))
                  )
                )
              )
              ;; 仅当本串存在非紧邻跳接时，汇总其余各串矩形块用于避让，常规连续串零开销
              (setq s-has-jump nil cur-other-slabs nil)
              (if (> (length smods) 1)
                (progn
                  (setq s-prev (car smods))
                  (foreach s-cur (cdr smods)
                    (if (and (not s-has-jump)
                             (or (> (abs (- (nth 3 s-cur) (nth 3 s-prev))) (* 1.15 mod-dx))
                                 (> (abs (- (nth 4 s-cur) (nth 4 s-prev))) (* 1.15 mod-dy))
                                 (and (> (abs (- (nth 3 s-cur) (nth 3 s-prev))) (* 0.35 mod-dx))
                                      (> (abs (- (nth 4 s-cur) (nth 4 s-prev))) (* 0.35 mod-dy)))))
                      (setq s-has-jump T)
                    )
                    (setq s-prev s-cur)
                  )
                )
              )
              (if s-has-jump
                (foreach s-it str-slabs-all
                  (if (/= (car s-it) global-s-idx)
                    (foreach s-row (cdr s-it)
                      (setq cur-other-slabs (cons s-row cur-other-slabs))
                    )
                  )
                )
              )
              (setq ;; 跨排/跨通道跳接自动走直角正交线，并避让其他组串的组件
                    ortho-res    (pv:orthogonalize-string-pts smods ang mod-dx mod-dy route-poly cur-other-slabs chan-us chan-vs)
                    pts          (car ortho-res)
                    lyr          (pv:string-layer global-s-idx)
                    sid          (if (= id-mode "I")
                                   (strcat cur-inv-name "-" (pv:pad-int (1+ local-s-idx) 2))
                                   (pv:format-id parsed-id global-s-idx)))
              (if (> (cadr ortho-res) 0)
                (setq str-cross-other-cnt (+ str-cross-other-cnt (cadr ortho-res))
                      str-cross-sids      (cons sid str-cross-sids))
              )
              (setq lbl-str          (strcat sid " (" (itoa (length smods)) "块)")
                    p-start          (list (nth 1 (car smods)) (nth 2 (car smods)))
                    p-end            (list (nth 1 (last smods)) (nth 2 (last smods)))
                    start-l          (list (nth 3 (car smods)) (nth 4 (car smods)))
                    end-l            (list (nth 3 (last smods)) (nth 4 (last smods)))
                    lbl-res          (pv:find-best-label-pos-nonoverlap smods ang mod-dx mod-min txt-h global-s-idx lbl-str placed-lbl-boxes)
                    p-mid            (car lbl-res)
                    placed-lbl-boxes (cadr lbl-res)
                    jinfo        (pv:calc-string-jumper-len smods mod-dx mod-dy
                                                            *PV-CABLE-POS* *PV-CABLE-NEG* *PV-CABLE-BEND*
                                                            *PV-ADJ-ROW-ADD* *PV-CROSS-ADD* *PV-MIN-JUMPER*)
                    jump-len-m   (car jinfo)
                    jump-cnt     (cadr jinfo)
                    inv-jump-m   (+ inv-jump-m jump-len-m)
                    total-jump-m (+ total-jump-m jump-len-m)
                    lead-pos-m   0.0
                    lead-neg-m   0.0
                    lead-tot-m   0.0
                    vdrop-pct    0.0)

              (if (null inv-first-sid) (setq inv-first-sid sid))
              (setq inv-last-sid sid)

              ;; 若已布置本台逆变器位置：沿通道网络+本排排缝分别求正极(+)与负极(-)最短路径，
              ;; 正负极按 *PV-HR-PN-GAP* 贴邻并排、线束按 *PV-HR-BUNDLE-GAP* 有序错开（且按通道实测净半宽限幅），所画即所算！
              (if inv-pt
                (progn
                  (setq slot         (- local-s-idx (/ (- grp-n 1.0) 2.0))
                        b-off        (* slot *PV-HR-BUNDLE-GAP*)
                        off-pos      (- b-off (* 0.5 *PV-HR-PN-GAP*))
                        off-neg      (+ b-off (* 0.5 *PV-HR-PN-GAP*))
                        max-req-half (+ (* 0.5 (max 0.0 (- grp-n 1.0)) *PV-HR-BUNDLE-GAP*)
                                        (* 0.5 *PV-HR-PN-GAP*))
                        res-pos      (pv:route-homerun-in-boundary start-l inv-l route-poly chan-us chan-vs mod-slabs mod-dx mod-dy)
                        res-neg      (pv:route-homerun-in-boundary end-l   inv-l route-poly chan-us chan-vs mod-slabs mod-dx mod-dy)
                        c-pos        (car res-pos)
                        c-neg        (car res-neg)
                        ;; 逆变器接入端子按来线方向自动收口于圆周外缘，不再穿进圆心压住编号文字！
                        term-pos     (pv:calc-inv-rim-term c-pos inv-l inv-rad slot T)
                        term-neg     (pv:calc-inv-rim-term c-neg inv-l inv-rad slot nil))
                  (if (or (cadr res-pos) (cadr res-neg)) (setq fb-cnt (1+ fb-cnt)))
                  (setq all-hr-routes (cons c-pos (cons c-neg all-hr-routes))
                        route-pos     (pv:apply-ortho-offset c-pos off-pos max-req-half chan-u-hw chan-v-hw route-poly term-pos mod-slabs)
                        route-neg     (pv:apply-ortho-offset c-neg off-neg max-req-half chan-u-hw chan-v-hw route-poly term-neg mod-slabs)
                        comp-tot-cnt  (+ comp-tot-cnt 2)
                        plan-pos-m    (/ (pv:pts-length route-pos) 1000.0)
                        plan-neg-m    (/ (pv:pts-length route-neg) 1000.0)
                        lead-pos-m    (+ (max 0.0 (- plan-pos-m ded-pos-m)) *PV-END-DROP*)
                        lead-neg-m    (+ (max 0.0 (- plan-neg-m ded-neg-m)) *PV-END-DROP*)
                        lead-tot-m    (+ lead-pos-m lead-neg-m)
                        inv-lead-m    (+ inv-lead-m lead-tot-m)
                        total-lead-m  (+ total-lead-m lead-tot-m))
                  (if (pv:verify-route-compliance route-pos mod-slabs) (setq comp-ok-cnt (1+ comp-ok-cnt)))
                  (if (pv:verify-route-compliance route-neg mod-slabs) (setq comp-ok-cnt (1+ comp-ok-cnt)))
                  (if show-hr-p
                    (if (= hr-mode "D")
                      ;; 正负双线沿通道模式：正极绘至 PV_DC_POS(朱红)，负极绘至 PV_DC_NEG(青蓝虚线)
                      (progn
                        (pv:draw-pline (mapcar '(lambda (lp) (pv:l2w lp ang)) route-pos)
                                       "PV_DC_POS" (* line-w 0.42) nil)
                        (pv:draw-pline (mapcar '(lambda (lp) (pv:l2w lp ang)) route-neg)
                                       "PV_DC_NEG" (* line-w 0.42) nil)
                      )
                      ;; 单线示意模式：绘较短一条至 PV_INVERTER_LINE(紫红)，同样精准止步于圆周外缘
                      (progn
                        (setq best-route (if (<= plan-pos-m plan-neg-m)
                                           (pv:apply-ortho-offset c-pos b-off (* 0.5 (max 0.0 (- grp-n 1.0)) *PV-HR-BUNDLE-GAP*) chan-u-hw chan-v-hw route-poly term-pos mod-slabs)
                                           (pv:apply-ortho-offset c-neg b-off (* 0.5 (max 0.0 (- grp-n 1.0)) *PV-HR-BUNDLE-GAP*) chan-u-hw chan-v-hw route-poly term-neg mod-slabs))
                              route-w    (mapcar '(lambda (lp) (pv:l2w lp ang)) best-route))
                        (pv:draw-pline route-w "PV_INVERTER_LINE" (* line-w 0.55) nil)
                      )
                    )
                  )
                )
              )

              ;; 直流压降校核 (含串内跳线 + 正负极全回路，按工作温度 *PV-CABLE-TEMP* 修正电阻率)
              (setq vdrop-pct (pv:calc-string-vdrop (length smods) *PV-MOD-VMP* *PV-MOD-IMP*
                                                    (+ jump-len-m lead-tot-m) *PV-CABLE-AREA*)
                    actual-calc-items
                      (cons (list sid (length smods) jump-cnt jump-len-m lead-pos-m lead-neg-m)
                            actual-calc-items))
              (if (> vdrop-pct inv-max-vd) (setq inv-max-vd vdrop-pct))
              (if (> vdrop-pct max-vdrop)  (setq max-vdrop  vdrop-pct))
              (if (> vdrop-pct 1.50)
                (setq over-vd-list (cons (list sid vdrop-pct (+ jump-len-m lead-tot-m) (length smods)) over-vd-list))
              )

              ;; 绘制带扩展数据 (XDATA V3) 的组串串联线（向后兼容旧版 8/14 项，新增压降%与电缆截面）
              (pv:draw-pline-xdata
                pts lyr line-w nil
                (list
                  (cons 1000 sid)
                  (cons 1070 (length smods))
                  (cons 1040 jump-len-m)
                  (cons 1040 (/ lead-tot-m 2.0))
                  (cons 1000 *PV-STR-MODE*)
                  (cons 1000 cur-inv-name)
                  (cons 1040 *PV-MOD-WP*)
                  (cons 1040 cur-inv-kw)
                  (cons 1040 lead-pos-m)
                  (cons 1040 lead-neg-m)
                  (cons 1040 *PV-CABLE-POS*)
                  (cons 1040 *PV-CABLE-NEG*)
                  (cons 1040 *PV-END-DROP*)
                  (cons 1070 jump-cnt)
                  (cons 1040 vdrop-pct)
                  (cons 1040 *PV-CABLE-AREA*)
                )
              )

              ;; 收集正负极标记与组串编号，待所有线条绘完后统一按“中层圆圈 -> 顶层遮罩文字”置顶绘制
              (if (< (distance p-start p-end) (* 2.6 mark-r))
                (setq p-plus  (pv:l2w (list (car start-l) (+ (cadr start-l) (* 0.18 mod-min))) ang)
                      p-minus (pv:l2w (list (car end-l)   (- (cadr end-l)   (* 0.18 mod-min))) ang))
                (setq p-plus p-start p-minus p-end)
              )
              (setq pending-pol-marks (cons (list p-plus p-minus) pending-pol-marks)
                    pending-str-lbls  (cons (list p-mid lbl-str) pending-str-lbls))

              (setq inv-mod-cnt  (+ inv-mod-cnt (length smods))
                    wired-mods   (+ wired-mods (length smods))
                    local-s-idx  (1+ local-s-idx)
                    global-s-idx (1+ global-s-idx))
            )

            (setq inv-reports
              (cons (list cur-inv-name cur-inv-kw (length cur-grp) inv-mod-cnt
                          inv-first-sid inv-last-sid inv-jump-m inv-lead-m inv-max-vd)
                    inv-reports))
            (setq k (1+ k))
          )

          ;; 统计主通道最大并发电缆根数与桥架规格建议
          (setq max-cables (if all-hr-routes (pv:tally-channel-traffic all-hr-routes) 0)
                tray-info  (if (> max-cables 0) (pv:recommend-tray-size max-cables *PV-CABLE-AREA*) nil))

          ;; 自动将默认逆变器起始编号顺延至下一台，方便紧接着布置下一个屋面分区
          (if (> inv-cnt 0)
            (progn
              (setq parsed-inv (pv:parse-id (nth 0 (last inv-plan))))
              (setq *PV-INV-NAME* (pv:format-id parsed-inv 1))
            )
          )

          ;; 对未成串的余量组件画红色提醒圆圈
          (if (> (length rem-mods) 0)
            (foreach it rem-mods
              (setq de
                (entmakex
                  (list '(0 . "CIRCLE")
                        '(100 . "AcDbEntity")
                        '(8 . "PV_LABEL")
                        '(62 . 1)
                        '(100 . "AcDbCircle")
                        (cons 10 (list (nth 1 it) (nth 2 it) 0.0))
                        (cons 40 (* mark-r 1.6)))
                )
              )
              (if de (setq mid-ents (cons de mid-ents)))
            )
          )

          ;; 统一绘制第 2 层（醒目逆变器圆标、正负极圆圈、标牌与概览外框）+ 第 3 层（全部带背景遮罩 MTEXT 置顶！）
          (foreach pm-it (reverse pending-pol-marks)
            (setq inv-ent-c (pv:draw-polarity-mark (car pm-it)  "+" mark-r ang))
            (if (car inv-ent-c)  (setq mid-ents (cons (car inv-ent-c)  mid-ents)))
            (if (cadr inv-ent-c) (setq top-ents (cons (cadr inv-ent-c) top-ents)))
            (setq inv-ent-c (pv:draw-polarity-mark (cadr pm-it) "-" mark-r ang))
            (if (car inv-ent-c)  (setq mid-ents (cons (car inv-ent-c)  mid-ents)))
            (if (cadr inv-ent-c) (setq top-ents (cons (cadr inv-ent-c) top-ents)))
          )
          (foreach sl-it (reverse pending-str-lbls)
            (setq de (pv:draw-mtext-masked (car sl-it) (cadr sl-it) txt-h ang "PV_LABEL" nil 5 nil))
            (if de (setq top-ents (cons de top-ents)))
          )
          (if inv-draw-items
            (progn
              (setq inv-draw-items (reverse inv-draw-items))
              ;; 绘制全部加粗逆变器圆标 + 圆内居中双行带遮罩编号/功率
              (foreach inv-it inv-draw-items
                (setq xd-inv    (list (cons 1000 "INV_ICON") (cons 1000 (nth 0 inv-it)))
                      inv-ent-c (pv:draw-inv-circle-xdata (nth 3 inv-it) inv-rad (* mark-r 0.24) "PV_INVERTER" nil xd-inv)
                      inv-ent-t (pv:draw-mtext-masked (nth 3 inv-it)
                                                      (strcat (nth 0 inv-it) "\\P" (pv:fmt-kw (nth 1 inv-it)) "kW")
                                                      (* txt-h 0.84) ang "PV_INVERTER" nil 5 xd-inv))
                (if inv-ent-c (setq mid-ents (cons inv-ent-c mid-ents)))
                (if inv-ent-t (setq top-ents (cons inv-ent-t top-ents)))
              )
              ;; 绘制逆变器直流接入说明（近邻自动合并为清爽汇总标牌，独立单台绘制紧凑双行遮罩短标）
              (setq callout-res (pv:draw-inv-callouts inv-draw-items inv-rad txt-h ang mod-bb *PV-CABLE-AREA*))
              (foreach de (car callout-res)  (if de (setq mid-ents (cons de mid-ents))))
              (foreach de (cadr callout-res) (if de (setq top-ents (cons de top-ents))))
            )
          )

          ;; 可选：在本区上方绘制分区装机概览框（带背景遮罩 MTEXT + XDATA 精准清理）
          (if (and area-note-p (> wired-mods 0))
            (progn
              (setq anchor-l (list (nth 0 mod-bb) (+ (nth 3 mod-bb) (* 0.8 mod-dy)))
                    ov-res   (pv:draw-area-overview-box
                               anchor-l ang txt-h wired-mods *PV-MOD-WP*
                               (length all-strs) *PV-STR-MODE* inv-cnt total-ac-kw
                               (if inv-plan (nth 0 (car inv-plan)) "")))
              (if (car ov-res)  (setq mid-ents (cons (car ov-res)  mid-ents)))
              (if (cadr ov-res) (setq top-ents (cons (cadr ov-res) top-ents)))
            )
          )

          ;; ActiveX SortentsTable 毫秒级强制层级：底层线条 < 中层圆标与边框 < 顶层全部带遮罩文字
          (if mid-ents (pv:move-ents-to-top mid-ents))
          (if top-ents (pv:move-ents-to-top top-ents))

          (pv:end-undo)
          (setq undo-started nil)
          (setvar "CMDECHO" old-cmdecho)

          (setq total-dc-kwp (/ (* wired-mods *PV-MOD-WP*) 1000.0))
          (princ "\n========================================================")
          (if (> cleared-cnt 0)
            (princ (strcat "\n[重排清理] 已清除本区域原有逆变器及接线图元: " (itoa cleared-cnt) " 个"))
          )
          (princ (strcat "\n[PVSTRING 完成] 共生成 " (itoa (length all-strs)) " 串 (" *PV-STR-MODE*
                         " 型, 主起串角 " chosen-corner
                         (if (> opt-str-cnt 0) (strcat ", 单串折回纠偏 " (itoa opt-str-cnt) " 串") "")
                         ", 跨通道 " (itoa cross-cnt) " 处)，分配至 "
                         (itoa inv-cnt) " 台逆变器 (交流总功率 " (pv:fmt-kw total-ac-kw) " kW):"))
          (foreach rep (reverse inv-reports)
            (setq inv-kwp (/ (* (nth 3 rep) *PV-MOD-WP*) 1000.0))
            (princ (strcat "\n  - " (nth 0 rep) " [" (pv:fmt-kw (nth 1 rep)) " kW]"
                           " : " (itoa (nth 2 rep)) " 串/" (itoa (* 2 (nth 2 rep))) "根 (" (itoa (nth 3 rep)) " 块, "
                           (rtos inv-kwp 2 2) " kWp, 容配 "
                           (if (> (nth 1 rep) 1e-4) (rtos (/ inv-kwp (nth 1 rep)) 2 2) "-") ")"
                           " | 跳线 " (rtos (nth 6 rep) 2 1) "m"
                           (if (> (nth 7 rep) 0.0)
                             (strcat " | 首尾引出 " (rtos (nth 7 rep) 2 1) "m | 最大压降 "
                                     (rtos (nth 8 rep) 2 2) "%")
                             "")))
          )
          (princ (strcat "\n  已接线组件合计: " (itoa wired-mods) " 块 (" (rtos total-dc-kwp 2 2)
                         " kWp) | 未成串余量: " (itoa (length rem-mods)) " 块"))
          (if (> total-ac-kw 1e-4)
            (princ (strcat "\n  综合容配比 (DC/AC): " (rtos (/ total-dc-kwp total-ac-kw) 2 2)))
          )
          (princ (strcat "\n  [直流电缆估算] 串内跳线: " (rtos total-jump-m 2 1)
                         " m | 首尾双极引出: " (rtos total-lead-m 2 1)
                         " m | 采购总长(×" (rtos *PV-CABLE-K* 2 2) "): "
                         (rtos (* (+ total-jump-m total-lead-m) *PV-CABLE-K*) 2 1) " m"
                         " (PV1-F 1x" (pv:fmt-kw *PV-CABLE-AREA*) "mm2)"))
          (if tray-info
            (princ (strcat "\n  [桥架/线槽建议] 主通道最大并发 " (itoa max-cables)
                           " 根直流电缆 -> 建议镀锌桥架 " (car tray-info)
                           " mm (估算填充率 " (rtos (cadr tray-info) 2 1) "% <= 40%)"))
          )
          (if (> max-vdrop 0.0)
            (progn
              (princ (strcat "\n  [直流压降校核] 最大单串压降: " (rtos max-vdrop 2 2)
                             "% (按 Vmp=" (rtos *PV-MOD-VMP* 2 1) "V, Imp=" (rtos *PV-MOD-IMP* 2 2)
                             "A, 1x" (pv:fmt-kw *PV-CABLE-AREA*) "mm2)"
                             (if (null over-vd-list) " -> 全部满足 <= 1.5% 规范要求!" "")))
              (if over-vd-list
                (progn
                  (princ (strcat "\n  [压降警告] 有 " (itoa (length over-vd-list))
                                 " 串直流压降超过 1.5%，建议缩短路径或升级 6mm2 电缆:"))
                  (foreach vd-item (reverse over-vd-list)
                    (setq v6-pct (pv:calc-string-vdrop (nth 3 vd-item) *PV-MOD-VMP* *PV-MOD-IMP* (nth 2 vd-item) 6.0))
                    (princ (strcat "\n    ! " (nth 0 vd-item) ": 压降 " (rtos (nth 1 vd-item) 2 2)
                                   "% (回路 " (rtos (nth 2 vd-item) 2 1) "m; 若改用 6mm2 降至 "
                                   (rtos v6-pct 2 2) "%)"))
                  )
                )
              )
            )
          )
          (princ (strcat "\n  [组串校核] 跨串穿行跳线: " (itoa str-cross-other-cnt) " 处"
                         (if (= str-cross-other-cnt 0)
                           "（全部组串走线均未穿过其他组串组件）"
                           "（孤立跨区跳接，可按需微调对应组串）")))
          (if (and inv-pts (> orient-opt-cnt 0))
            (princ (strcat "\n  [起串朝向优化] 已调整 " (itoa orient-opt-cnt)
                           " 串开口/起串角朝向所属逆变器"
                           (if (> orient-saved-m 0.05)
                             (strcat "，缩短双极汇流直线距约 " (rtos orient-saved-m 2 1) " m")
                             "（起串点(+)均已对齐近端）")))
          )
          (if (> comp-tot-cnt 0)
            (princ (strcat "\n  [通道校核] " (itoa comp-ok-cnt) "/" (itoa comp-tot-cnt)
                           " 根汇流线已严格沿通道/排缝走线"
                           (if (= comp-ok-cnt comp-tot-cnt)
                             "（无压盖组件）"
                             (strcat "（另有 " (itoa (- comp-tot-cnt comp-ok-cnt)) " 根因局部无可用通道已自动避让）"))))
          )
          (if (> fb-cnt 0)
            (princ (strcat "\n  [通道提示] 有 " (itoa fb-cnt) " 串因局部无可用通道采用了区域内兜底正交线。"))
          )
          (princ (strcat "\n  [算量与排线] 自带线 +" (rtos *PV-CABLE-POS* 2 0) "/-" (rtos *PV-CABLE-NEG* 2 0)
                         "mm | 端头返线 " (rtos *PV-END-DROP* 2 1) "m/极 | 正负贴邻 " (rtos *PV-HR-PN-GAP* 2 0)
                         "mm / 线束距 " (rtos *PV-HR-BUNDLE-GAP* 2 0) "mm"
                         (if (> total-lead-m 0.0)
                           (cond
                             ((not show-hr-p) " [图面未绘汇流线，双极实算已记录]")
                             ((= hr-mode "D") " [正极PV_DC_POS(红)/负极PV_DC_NEG(蓝)，可用 PVHR 一键显隐]")
                             (T               " [单线示意已绘至 PV_INVERTER_LINE，可用 PVHR 显隐]"))
                           "")))
          (princ "\n  下一步可运行 PVTABLE 生成汇总表/CSV，或运行 PVCALC 随时查看/导出完整电缆计算书。")
          (princ "\n========================================================\n")

          ;; 若用户在电缆计算书子面板点击了「生成CAD计算书表格」，立即基于本次实测路径绘制
          (if (and want-calc-tbl actual-calc-items)
            (progn
              (setq calc-ins-pt (getpoint "\n请点选 CAD 直流电缆计算书表格左上角插入点 (回车跳过): "))
              (if calc-ins-pt
                (progn
                  (setq calc-ins-pt (trans calc-ins-pt 1 0)
                        calc-params (list *PV-CABLE-POS* *PV-CABLE-NEG* *PV-CABLE-BEND* *PV-MIN-JUMPER*
                                          *PV-ADJ-ROW-ADD* *PV-CROSS-ADD* *PV-END-DROP* *PV-CABLE-K*
                                          *PV-CABLE-AREA* *PV-CABLE-TEMP* *PV-MOD-VMP* *PV-MOD-IMP*
                                          *PV-HR-PN-GAP* *PV-HR-BUNDLE-GAP* *PV-CALC-REF-DIST*))
                  (setvar "CMDECHO" 0)
                  (pv:begin-undo)
                  (setq undo-started T)
                  (pv:draw-cad-calc-table calc-ins-pt *PV-TBL-H* "ACTUAL" (reverse actual-calc-items) calc-params max-cables)
                  (pv:end-undo)
                  (setq undo-started nil)
                  (setvar "CMDECHO" old-cmdecho)
                  (princ "\n[OK] 已在 PV_TABLE 图层生成基于实测路径的「直流电缆算量与压降计算书」表格。")
                )
              )
            )
          )
        )
      )
    )
  )
  (princ)
)


;;; ============================================================================
;;; 汇流汇总表内部辅助：读取组串 XDATA、绘制 CAD 表格、导出 CSV
;;; ============================================================================

;; 从组串多段线读取记录 ->
;;   (inv-name sid str-mode mod-cnt mod-wp jump-len-m lead-pos-m lead-neg-m inv-kw is-v2 cpos-mm cneg-mm end-drop-m jump-cnt vdrop-pct cab-area)
;;   兼容新版 16 项 XDATA(V3: 含压降与截面)、14 项(V2) 与旧版 7~8 项 XDATA(V1)
(defun pv:read-string-record (ent fallback-idx
                              / ed xd app-xd pts sid mod-cnt slen hr1 mode inv wp inv-kw
                                is-v2 lead-pos lead-neg cpos cneg edrop jcnt vdrop carea)
  (setq ed (entget ent '("PVHELPER"))
        xd (cdr (assoc -3 ed))
        app-xd (if xd (cdr (assoc "PVHELPER" xd)) nil))
  (if (and app-xd (>= (length app-xd) 7))
    (progn
      (setq sid      (cdr (nth 0 app-xd))
            mod-cnt  (cdr (nth 1 app-xd))
            slen     (cdr (nth 2 app-xd))
            hr1      (cdr (nth 3 app-xd))
            mode     (cdr (nth 4 app-xd))
            inv      (cdr (nth 5 app-xd))
            wp       (cdr (nth 6 app-xd))
            inv-kw   (if (>= (length app-xd) 8)  (cdr (nth 7 app-xd))  0.0)
            is-v2    (>= (length app-xd) 10)
            lead-pos (if is-v2 (cdr (nth 8 app-xd)) hr1)
            lead-neg (if is-v2 (cdr (nth 9 app-xd)) hr1)
            cpos     (if (>= (length app-xd) 11) (cdr (nth 10 app-xd)) *PV-CABLE-POS*)
            cneg     (if (>= (length app-xd) 12) (cdr (nth 11 app-xd)) *PV-CABLE-NEG*)
            edrop    (if (>= (length app-xd) 13) (cdr (nth 12 app-xd)) *PV-END-DROP*)
            jcnt     (if (>= (length app-xd) 14) (cdr (nth 13 app-xd)) 0)
            carea    (if (>= (length app-xd) 16) (cdr (nth 15 app-xd)) *PV-CABLE-AREA*)
            vdrop    (if (>= (length app-xd) 15)
                       (cdr (nth 14 app-xd))
                       (pv:calc-string-vdrop mod-cnt *PV-MOD-VMP* *PV-MOD-IMP*
                                             (+ (if is-v2 slen 0.0) lead-pos lead-neg) carea)))
      (list inv sid mode mod-cnt wp slen lead-pos lead-neg inv-kw is-v2 cpos cneg edrop jcnt vdrop carea)
    )
    ;; 兼容旧版未带 XDATA 的 PV_STRING_* 多段线
    (progn
      (setq pts     (pv:get-lwpoly-pts ent)
            mod-cnt (length pts)
            slen    (/ (pv:pts-length pts) 1000.0)
            sid     (strcat "STR-" (pv:pad-int fallback-idx 2)))
      (list "-" sid "-" mod-cnt *PV-MOD-WP* slen 0.0 0.0 0.0 nil *PV-CABLE-POS* *PV-CABLE-NEG* *PV-END-DROP* 0 0.0 *PV-CABLE-AREA*)
    )
  )
)

;; 计算单条组串记录的工程采购直流电缆总长 (m)
;; V2 记录: (串内跳线净长 + 正极引出净长 + 负极引出净长) * cable-k
;; 旧版 V1 记录: 避免把旧版组件中心几何长误计入采购，沿用 (正+负引出) * cable-k
(defun pv:rec-dc-total (rec cable-k / jump-m lead-tot)
  (setq jump-m   (nth 5 rec)
        lead-tot (+ (nth 6 rec) (nth 7 rec)))
  (if (nth 9 rec)
    (* (+ jump-m lead-tot) cable-k)
    (* lead-tot cable-k)
  )
)

;; CSV 字段安全转义
(defun pv:csv-cell (s / i len ch out need-q)
  (setq len (strlen s) i 1 out "" need-q nil)
  (while (<= i len)
    (setq ch (substr s i 1))
    (cond
      ((= ch "\"") (setq out (strcat out "\"\"") need-q T))
      ((= ch ",")  (setq out (strcat out ",")    need-q T))
      (T           (setq out (strcat out ch)))
    )
    (setq i (1+ i))
  )
  (if need-q (strcat "\"" out "\"") out)
)

;; 构建统一表格行序列（工程采购口径：串内跳线 + 首尾双极引出 -> 直流采购总长，含逆变器小计与总计）
;; ascii-p = T 时输出英文标签（供 CSV），nil 时输出中文标签（供 CAD 表格）
;; 返回每行格式:
;;   (list row-kind c0 c1 c2 c3 c4 c5 c6 c7 c8 inv-kw-str lead-pos-s lead-neg-s jcnt-s cpos-s cneg-s edrop-s)
;;   c0..c8: 序号 逆变器 组串编号 走线/比 块数 容量(kWp) 串内跳线(m) 首尾引出(m) 直流总长(m)
(defun pv:build-table-rows (recs cable-k wp-override ascii-p
                            / uniq-invs multi-p rows idx prev-inv prev-inv-kw
                              sub-s sub-cnt sub-kw sub-jmp sub-lead sub-lpos sub-lneg sub-jcnt sub-dc sub-maxvd
                              tot-cnt tot-kw tot-jmp tot-lead tot-lpos tot-lneg tot-jcnt tot-dc tot-maxvd tot-ac-kw
                              rec inv sid mode cnt wp kw jmp lpos lneg ltot dc inv-kw cpos cneg edrop jcnt vd carea
                              sub-inv-lbl sub-ratio-lbl tot-inv-lbl tot-ratio-lbl)
  ;; 统计去重后的逆变器数量与交流总功率
  (setq uniq-invs nil tot-ac-kw 0.0)
  (foreach rec recs
    (if (not (member (nth 0 rec) uniq-invs))
      (progn
        (setq uniq-invs (cons (nth 0 rec) uniq-invs))
        (if (and (nth 8 rec) (> (nth 8 rec) 0.0))
          (setq tot-ac-kw (+ tot-ac-kw (nth 8 rec)))
        )
      )
    )
  )
  (setq multi-p     (> (length uniq-invs) 1)
        rows        nil
        idx         1
        prev-inv    nil
        prev-inv-kw 0.0
        sub-s 0 sub-cnt 0 sub-kw 0.0 sub-jmp 0.0 sub-lead 0.0 sub-lpos 0.0 sub-lneg 0.0 sub-jcnt 0 sub-dc 0.0 sub-maxvd 0.0
        tot-cnt 0 tot-kw 0.0 tot-jmp 0.0 tot-lead 0.0 tot-lpos 0.0 tot-lneg 0.0 tot-jcnt 0 tot-dc 0.0 tot-maxvd 0.0)

  (foreach rec recs
    (setq inv    (nth 0 rec)
          sid    (nth 1 rec)
          mode   (nth 2 rec)
          cnt    (nth 3 rec)
          wp     (if wp-override wp-override (nth 4 rec))
          jmp    (nth 5 rec)
          lpos   (nth 6 rec)
          lneg   (nth 7 rec)
          ltot   (+ lpos lneg)
          inv-kw (if (nth 8 rec) (nth 8 rec) 0.0)
          cpos   (nth 10 rec)
          cneg   (nth 11 rec)
          edrop  (nth 12 rec)
          jcnt   (nth 13 rec)
          vd     (if (nth 14 rec) (nth 14 rec) 0.0)
          carea  (if (nth 15 rec) (nth 15 rec) *PV-CABLE-AREA*)
          kw     (/ (* cnt wp) 1000.0)
          dc     (pv:rec-dc-total rec cable-k))

    ;; 切换到下一台逆变器前，插入上一台的小计行
    (if (and multi-p prev-inv (/= inv prev-inv))
      (progn
        (setq sub-inv-lbl   (if (> prev-inv-kw 0.0)
                              (strcat prev-inv "(" (pv:fmt-kw prev-inv-kw) "kW)")
                              prev-inv)
              sub-ratio-lbl (if (> prev-inv-kw 0.0)
                              (if ascii-p
                                (strcat "R" (rtos (/ sub-kw prev-inv-kw) 2 2))
                                (strcat "比" (rtos (/ sub-kw prev-inv-kw) 2 2)))
                              "-"))
        (setq rows
          (cons (list "SUB"
                      (if ascii-p "SUBTOTAL" "小计")
                      sub-inv-lbl
                      (if ascii-p (strcat (itoa sub-s) "_Strings") (strcat (itoa sub-s) "串"))
                      sub-ratio-lbl
                      (itoa sub-cnt)
                      (rtos sub-kw 2 2)
                      (rtos sub-jmp 2 1)
                      (rtos sub-lead 2 1)
                      (rtos sub-dc 2 1)
                      (if (> prev-inv-kw 0.0) (pv:fmt-kw prev-inv-kw) "")
                      (rtos sub-lpos 2 1)
                      (rtos sub-lneg 2 1)
                      (itoa sub-jcnt)
                      "" "" ""
                      (rtos sub-maxvd 2 2)
                      "")
                rows)
              sub-s 0 sub-cnt 0 sub-kw 0.0 sub-jmp 0.0 sub-lead 0.0 sub-lpos 0.0 sub-lneg 0.0 sub-jcnt 0 sub-dc 0.0 sub-maxvd 0.0)
      )
    )

    ;; 数据行
    (setq rows
      (cons (list "DATA"
                  (itoa idx) inv sid mode (itoa cnt)
                  (rtos kw 2 2) (rtos jmp 2 1) (rtos ltot 2 1) (rtos dc 2 1)
                  (if (> inv-kw 0.0) (pv:fmt-kw inv-kw) "")
                  (rtos lpos 2 1)
                  (rtos lneg 2 1)
                  (itoa jcnt)
                  (rtos cpos 2 0)
                  (rtos cneg 2 0)
                  (rtos edrop 2 2)
                  (rtos vd 2 2)
                  (pv:fmt-kw carea))
            rows)
          prev-inv    inv
          prev-inv-kw inv-kw
          sub-s       (1+ sub-s)
          sub-cnt     (+ sub-cnt cnt)
          sub-kw      (+ sub-kw kw)
          sub-jmp     (+ sub-jmp jmp)
          sub-lead    (+ sub-lead ltot)
          sub-lpos    (+ sub-lpos lpos)
          sub-lneg    (+ sub-lneg lneg)
          sub-jcnt    (+ sub-jcnt jcnt)
          sub-dc      (+ sub-dc dc)
          sub-maxvd   (if (> vd sub-maxvd) vd sub-maxvd)
          tot-cnt     (+ tot-cnt cnt)
          tot-kw      (+ tot-kw kw)
          tot-jmp     (+ tot-jmp jmp)
          tot-lead    (+ tot-lead ltot)
          tot-lpos    (+ tot-lpos lpos)
          tot-lneg    (+ tot-lneg lneg)
          tot-jcnt    (+ tot-jcnt jcnt)
          tot-dc      (+ tot-dc dc)
          tot-maxvd   (if (> vd tot-maxvd) vd tot-maxvd)
          idx         (1+ idx))
  )

  ;; 最后一台逆变器的小计行
  (if (and multi-p prev-inv)
    (progn
      (setq sub-inv-lbl   (if (> prev-inv-kw 0.0)
                            (strcat prev-inv "(" (pv:fmt-kw prev-inv-kw) "kW)")
                            prev-inv)
            sub-ratio-lbl (if (> prev-inv-kw 0.0)
                            (if ascii-p
                              (strcat "R" (rtos (/ sub-kw prev-inv-kw) 2 2))
                              (strcat "比" (rtos (/ sub-kw prev-inv-kw) 2 2)))
                            "-"))
      (setq rows
        (cons (list "SUB"
                    (if ascii-p "SUBTOTAL" "小计")
                    sub-inv-lbl
                    (if ascii-p (strcat (itoa sub-s) "_Strings") (strcat (itoa sub-s) "串"))
                    sub-ratio-lbl
                    (itoa sub-cnt)
                    (rtos sub-kw 2 2)
                    (rtos sub-jmp 2 1)
                    (rtos sub-lead 2 1)
                    (rtos sub-dc 2 1)
                    (if (> prev-inv-kw 0.0) (pv:fmt-kw prev-inv-kw) "")
                    (rtos sub-lpos 2 1)
                    (rtos sub-lneg 2 1)
                    (itoa sub-jcnt)
                    "" "" ""
                    (rtos sub-maxvd 2 2)
                    "")
              rows))
    )
  )

  ;; 总合计行
  (setq tot-inv-lbl   (if (> tot-ac-kw 0.0)
                        (if ascii-p
                          (strcat (itoa (length uniq-invs)) "Inv_" (pv:fmt-kw tot-ac-kw) "kW")
                          (strcat (itoa (length uniq-invs)) "台/" (pv:fmt-kw tot-ac-kw) "kW"))
                        (if ascii-p
                          (strcat (itoa (length uniq-invs)) "_Inv")
                          (strcat (itoa (length uniq-invs)) "台")))
        tot-ratio-lbl (if (> tot-ac-kw 0.0)
                        (if ascii-p
                          (strcat "R" (rtos (/ tot-kw tot-ac-kw) 2 2))
                          (strcat "比" (rtos (/ tot-kw tot-ac-kw) 2 2)))
                        "-"))
  (setq rows
    (cons (list "TOT"
                (if ascii-p "TOTAL" "总计")
                tot-inv-lbl
                (if ascii-p (strcat (itoa (length recs)) "_Strings") (strcat (itoa (length recs)) "串"))
                tot-ratio-lbl
                (itoa tot-cnt)
                (rtos tot-kw 2 2)
                (rtos tot-jmp 2 1)
                (rtos tot-lead 2 1)
                (rtos tot-dc 2 1)
                (if (> tot-ac-kw 0.0) (pv:fmt-kw tot-ac-kw) "")
                (rtos tot-lpos 2 1)
                (rtos tot-lneg 2 1)
                (itoa tot-jcnt)
                "" "" ""
                (rtos tot-maxvd 2 2)
                "")
          rows))

  (reverse rows)
)

;; 导出全中文 GBK 表头 CSV（Windows 11 Excel 双击直开零乱码：含跳线、正负引出、压降与截面）
(defun pv:export-csv (filepath recs cable-k wp-override / fp trows tr)
  (setq fp (open filepath "w"))
  (if (not fp)
    nil
    (progn
      (write-line "序号,逆变器,组串编号,走线/容配,组件块数,直流容量(kWp),跳线处数,串内跳线(m),正极引出(m),负极引出(m),双极引出合计(m),直流采购总长(m),压降(%),电缆截面(mm2),逆变器功率(kW),自带正极(mm),自带负极(mm),端头返线(m/极),余量系数" fp)
      (setq trows (pv:build-table-rows recs cable-k wp-override nil))
      (foreach tr trows
        (write-line
          (strcat (pv:csv-cell (nth 1 tr)) ","
                  (pv:csv-cell (nth 2 tr)) ","
                  (pv:csv-cell (nth 3 tr)) ","
                  (pv:csv-cell (nth 4 tr)) ","
                  (nth 5 tr) ","
                  (nth 6 tr) ","
                  (nth 13 tr) ","
                  (nth 7 tr) ","
                  (nth 11 tr) ","
                  (nth 12 tr) ","
                  (nth 8 tr) ","
                  (nth 9 tr) ","
                  (nth 17 tr) ","
                  (nth 18 tr) ","
                  (pv:csv-cell (nth 10 tr)) ","
                  (nth 14 tr) ","
                  (nth 15 tr) ","
                  (nth 16 tr) ","
                  (rtos cable-k 2 2))
          fp
        )
      )
      (close fp)
      T
    )
  )
)

;; 在 CAD 图纸中用纯 entmake 绘制规范组串汇流汇总表（支持多逆变器自动小计行与功率容配比）
(defun pv:draw-cad-table (ins-pt txt-h recs cable-k wp-override
                          / col-w col-x x0 y0 tot-w row-h title-h trows num-rows
                            y-hdr y-data y-bot x-cur cw headers ci cx cy idx tr kind vals col-c h-cur border-w)
  ;; 列宽按字高倍数定义：序号 逆变器 组串编号 走线/容配 块数 容量(kWp) 串内长(m) 汇流单程(m) 直流双线(m)
  (setq col-w (mapcar '(lambda (k) (* k txt-h))
                      '(4.5 10.5 9.5 5.5 5.0 7.5 7.5 8.5 8.5))
        x0 (car ins-pt)
        y0 (cadr ins-pt)
        title-h (* 2.8 txt-h)
        row-h   (* 2.2 txt-h)
        border-w (* 0.08 txt-h)
        trows    (pv:build-table-rows recs cable-k wp-override nil)
        num-rows (length trows))

  ;; 计算每列左边界 X 坐标及总宽
  (setq x-cur x0 col-x nil)
  (foreach cw col-w
    (setq col-x (cons x-cur col-x)
          x-cur (+ x-cur cw))
  )
  (setq col-x  (reverse col-x)
        tot-w  (- x-cur x0)
        y-hdr  (- y0 title-h)
        y-data (- y-hdr row-h)
        y-bot  (- y-data (* num-rows row-h)))

  ;; 1. 外边框加粗闭合多段线
  (entmake
    (list '(0 . "LWPOLYLINE")
          '(100 . "AcDbEntity")
          '(8 . "PV_TABLE")
          '(100 . "AcDbPolyline")
          '(90 . 4)
          '(70 . 1)
          (cons 43 border-w)
          (cons 10 (list x0 y0))
          (cons 10 (list (+ x0 tot-w) y0))
          (cons 10 (list (+ x0 tot-w) y-bot))
          (cons 10 (list x0 y-bot)))
  )

  ;; 2. 标题栏文字与分隔线
  (pv:draw-text (list (+ x0 (/ tot-w 2.0)) (- y0 (/ title-h 2.0)))
                "光伏组串及直流汇流汇总表"
                (* 1.25 txt-h) 0.0 "PV_TABLE" nil)
  (pv:draw-pline (list (list x0 y-hdr) (list (+ x0 tot-w) y-hdr)) "PV_TABLE" (* 0.06 txt-h) nil)

  ;; 3. 表头行（直接按工程采购口径：串内跳线 / 首尾引出 / 直流总长）
  (setq headers '("序号" "逆变器" "组串编号" "走线/比" "块数" "容量(kWp)" "串内跳线(m)" "首尾引出(m)" "直流总长(m)")
        cy (- y-hdr (/ row-h 2.0))
        ci 0)
  (while (< ci (length headers))
    (setq cx (+ (nth ci col-x) (/ (nth ci col-w) 2.0)))
    (pv:draw-text (list cx cy) (nth ci headers) txt-h 0.0 "PV_TABLE" 2)
    (setq ci (1+ ci))
  )
  (pv:draw-pline (list (list x0 y-data) (list (+ x0 tot-w) y-data)) "PV_TABLE" (* 0.06 txt-h) nil)

  ;; 4. 逐行写入数据行、逆变器小计行与总计行
  (setq idx 0)
  (foreach tr trows
    (setq kind  (car tr)
          vals  (cdr tr)
          cy    (- y-data (* (+ idx 0.5) row-h))
          col-c (cond ((= kind "TOT") 3) ((= kind "SUB") 4) (T nil))
          h-cur (if (= kind "DATA") (* 0.9 txt-h) (* 0.96 txt-h))
          ci    0)
    ;; 总计行上方加粗分隔线
    (if (= kind "TOT")
      (pv:draw-pline (list (list x0 (- y-data (* idx row-h)))
                           (list (+ x0 tot-w) (- y-data (* idx row-h))))
                     "PV_TABLE" (* 0.06 txt-h) nil)
    )
    (while (< ci (length headers))
      (setq cx (+ (nth ci col-x) (/ (nth ci col-w) 2.0)))
      (pv:draw-text (list cx cy) (nth ci vals) h-cur 0.0 "PV_TABLE" col-c)
      (setq ci (1+ ci))
    )
    (setq idx (1+ idx))
    (if (< idx num-rows)
      (pv:draw-line (list x0 (- y-data (* idx row-h)))
                    (list (+ x0 tot-w) (- y-data (* idx row-h)))
                    "PV_TABLE"
                    (if (= kind "SUB") 4 nil))
    )
  )

  ;; 5. 内部竖线（从表头顶 y-hdr 到底部 y-bot）
  (foreach x-line (cdr col-x)
    (pv:draw-line (list x-line y-hdr) (list x-line y-bot) "PV_TABLE" nil)
  )

  ;; 6. 表底说明注释（含电缆参数、最大直流压降校核与桥架规格参考）
  (pv:draw-text-left
    (list x0 (- y-bot (* 1.35 txt-h)))
    (strcat "注: 直流总长 = (串内跳线 + 首尾双极引出) x 余量系数(" (rtos cable-k 2 2)
            ")；已扣自带线(+" (rtos *PV-CABLE-POS* 2 0) "/-" (rtos *PV-CABLE-NEG* 2 0)
            "mm)，端头返线(" (rtos *PV-END-DROP* 2 1) "m/极)，电缆 1x" (pv:fmt-kw *PV-CABLE-AREA*)
            "mm2；最大单串压降 " (nth 17 (last trows)) "%。")
    (* 0.72 txt-h)
    "PV_TABLE"
    8
  )
)

;; 构建按逆变器聚合的精简汇总行序列（每台逆变器一行 + 总计行）
;; 返回每行格式: (list kind c0 c1 c2 c3 c4 c5 c6 c7 jmp-s lead-s)
;;   列: 序号 | 逆变器 | 额定功率(kW) | 接入串数 | 组件块数 | 直流容量(kWp) | 容配比 | 直流总长(m)
(defun pv:build-inv-summary-rows (recs cable-k wp-override ascii-p
                                  / grp-map rec inv cnt wp kw jmp ltot dc inv-kw entry
                                    old-vals rows idx tot-ac tot-s tot-m tot-kw tot-jmp tot-lead tot-dc
                                    nm ac sc mc dckw jsum lsum dcm ratio-s)
  ;; recs 已按逆变器名排序，按出现顺序聚合每台逆变器
  (setq grp-map nil)
  (foreach rec recs
    (setq inv    (nth 0 rec)
          cnt    (nth 3 rec)
          wp     (if wp-override wp-override (nth 4 rec))
          jmp    (nth 5 rec)
          ltot   (+ (nth 6 rec) (nth 7 rec))
          inv-kw (if (nth 8 rec) (nth 8 rec) 0.0)
          kw     (/ (* cnt wp) 1000.0)
          dc     (pv:rec-dc-total rec cable-k)
          entry  (assoc inv grp-map))
    (if entry
      (progn
        (setq old-vals (cdr entry))
        (setq grp-map
          (subst (list inv
                       (if (> (nth 0 old-vals) 0.0) (nth 0 old-vals) inv-kw)
                       (1+ (nth 1 old-vals))
                       (+ (nth 2 old-vals) cnt)
                       (+ (nth 3 old-vals) kw)
                       (+ (nth 4 old-vals) jmp)
                       (+ (nth 5 old-vals) ltot)
                       (+ (nth 6 old-vals) dc))
                 entry
                 grp-map))
      )
      (setq grp-map (append grp-map (list (list inv inv-kw 1 cnt kw jmp ltot dc))))
    )
  )

  (setq rows nil idx 1
        tot-ac 0.0 tot-s 0 tot-m 0 tot-kw 0.0 tot-jmp 0.0 tot-lead 0.0 tot-dc 0.0)
  (foreach entry grp-map
    (setq nm   (nth 0 entry)
          ac   (nth 1 entry)
          sc   (nth 2 entry)
          mc   (nth 3 entry)
          dckw (nth 4 entry)
          jsum (nth 5 entry)
          lsum (nth 6 entry)
          dcm  (nth 7 entry)
          ratio-s (if (> ac 1e-4) (rtos (/ dckw ac) 2 2) "-"))
    (setq rows
      (cons (list "DATA"
                  (itoa idx)
                  nm
                  (if (> ac 1e-4) (pv:fmt-kw ac) "-")
                  (itoa sc)
                  (itoa mc)
                  (rtos dckw 2 2)
                  ratio-s
                  (rtos dcm 2 1)
                  (rtos jsum 2 1)
                  (rtos lsum 2 1))
            rows)
          tot-ac   (+ tot-ac ac)
          tot-s    (+ tot-s sc)
          tot-m    (+ tot-m mc)
          tot-kw   (+ tot-kw dckw)
          tot-jmp  (+ tot-jmp jsum)
          tot-lead (+ tot-lead lsum)
          tot-dc   (+ tot-dc dcm)
          idx      (1+ idx))
  )

  (setq rows
    (cons (list "TOT"
                (if ascii-p "TOTAL" "总计")
                (if ascii-p (strcat (itoa (length grp-map)) "_Inv") (strcat (itoa (length grp-map)) "台"))
                (if (> tot-ac 1e-4) (pv:fmt-kw tot-ac) "-")
                (itoa tot-s)
                (itoa tot-m)
                (rtos tot-kw 2 2)
                (if (> tot-ac 1e-4) (rtos (/ tot-kw tot-ac) 2 2) "-")
                (rtos tot-dc 2 1)
                (rtos tot-jmp 2 1)
                (rtos tot-lead 2 1))
          rows))
  (reverse rows)
)

;; 导出按逆变器精简汇总全中文 GBK CSV（Windows 11 Excel 双击直开零乱码）
(defun pv:export-inv-csv (filepath recs cable-k wp-override / fp trows tr)
  (setq fp (open filepath "w"))
  (if (not fp)
    nil
    (progn
      (write-line "序号,逆变器,额定功率(kW),接入串数,组件块数,直流容量(kWp),容配比,串内跳线(m),双极引出(m),直流采购总长(m),余量系数" fp)
      (setq trows (pv:build-inv-summary-rows recs cable-k wp-override nil))
      (foreach tr trows
        (write-line
          (strcat (pv:csv-cell (nth 1 tr)) ","
                  (pv:csv-cell (nth 2 tr)) ","
                  (pv:csv-cell (nth 3 tr)) ","
                  (nth 4 tr) ","
                  (nth 5 tr) ","
                  (nth 6 tr) ","
                  (pv:csv-cell (nth 7 tr)) ","
                  (nth 9 tr) ","
                  (nth 10 tr) ","
                  (nth 8 tr) ","
                  (rtos cable-k 2 2))
          fp
        )
      )
      (close fp)
      T
    )
  )
)

;; 在 CAD 图纸中绘制“按逆变器精简汇总表”
(defun pv:draw-cad-inv-table (ins-pt txt-h recs cable-k wp-override
                              / col-w col-x x0 y0 tot-w row-h title-h trows num-rows
                                y-hdr y-data y-bot x-cur cw headers ci cx cy idx tr kind vals col-c h-cur border-w)
  (setq col-w (mapcar '(lambda (k) (* k txt-h))
                      '(4.5 9.5 8.5 6.5 6.5 9.0 6.5 9.5))
        x0 (car ins-pt)
        y0 (cadr ins-pt)
        title-h (* 2.8 txt-h)
        row-h   (* 2.2 txt-h)
        border-w (* 0.08 txt-h)
        trows    (pv:build-inv-summary-rows recs cable-k wp-override nil)
        num-rows (length trows))

  (setq x-cur x0 col-x nil)
  (foreach cw col-w
    (setq col-x (cons x-cur col-x)
          x-cur (+ x-cur cw))
  )
  (setq col-x  (reverse col-x)
        tot-w  (- x-cur x0)
        y-hdr  (- y0 title-h)
        y-data (- y-hdr row-h)
        y-bot  (- y-data (* num-rows row-h)))

  (entmake
    (list '(0 . "LWPOLYLINE")
          '(100 . "AcDbEntity")
          '(8 . "PV_TABLE")
          '(100 . "AcDbPolyline")
          '(90 . 4)
          '(70 . 1)
          (cons 43 border-w)
          (cons 10 (list x0 y0))
          (cons 10 (list (+ x0 tot-w) y0))
          (cons 10 (list (+ x0 tot-w) y-bot))
          (cons 10 (list x0 y-bot)))
  )

  (pv:draw-text (list (+ x0 (/ tot-w 2.0)) (- y0 (/ title-h 2.0)))
                "光伏逆变器配置及装机容量汇总表"
                (* 1.25 txt-h) 0.0 "PV_TABLE" nil)
  (pv:draw-pline (list (list x0 y-hdr) (list (+ x0 tot-w) y-hdr)) "PV_TABLE" (* 0.06 txt-h) nil)

  (setq headers '("序号" "逆变器" "额定功率(kW)" "接入串数" "组件块数" "直流容量(kWp)" "容配比" "直流总长(m)")
        cy (- y-hdr (/ row-h 2.0))
        ci 0)
  (while (< ci (length headers))
    (setq cx (+ (nth ci col-x) (/ (nth ci col-w) 2.0)))
    (pv:draw-text (list cx cy) (nth ci headers) txt-h 0.0 "PV_TABLE" 2)
    (setq ci (1+ ci))
  )
  (pv:draw-pline (list (list x0 y-data) (list (+ x0 tot-w) y-data)) "PV_TABLE" (* 0.06 txt-h) nil)

  (setq idx 0)
  (foreach tr trows
    (setq kind  (car tr)
          vals  (cdr tr)
          cy    (- y-data (* (+ idx 0.5) row-h))
          col-c (if (= kind "TOT") 3 nil)
          h-cur (if (= kind "DATA") (* 0.92 txt-h) (* 0.98 txt-h))
          ci    0)
    (if (= kind "TOT")
      (pv:draw-pline (list (list x0 (- y-data (* idx row-h)))
                           (list (+ x0 tot-w) (- y-data (* idx row-h))))
                     "PV_TABLE" (* 0.06 txt-h) nil)
    )
    (while (< ci (length headers))
      (setq cx (+ (nth ci col-x) (/ (nth ci col-w) 2.0)))
      (pv:draw-text (list cx cy) (nth ci vals) h-cur 0.0 "PV_TABLE" col-c)
      (setq ci (1+ ci))
    )
    (setq idx (1+ idx))
    (if (< idx num-rows)
      (pv:draw-line (list x0 (- y-data (* idx row-h)))
                    (list (+ x0 tot-w) (- y-data (* idx row-h)))
                    "PV_TABLE" nil)
    )
  )

  (foreach x-line (cdr col-x)
    (pv:draw-line (list x-line y-hdr) (list x-line y-bot) "PV_TABLE" nil)
  )

  (pv:draw-text-left
    (list x0 (- y-bot (* 1.35 txt-h)))
    (strcat "注: 直流总长 = (串内跳线 + 首尾双极引出) x 余量系数(" (rtos cable-k 2 2)
            ")；已扣除组件自带线并计入跨排/跨支架及端头返线余量。")
    (* 0.72 txt-h)
    "PV_TABLE"
    8
  )
)


;;; ============================================================================
;;; 命令 3: PVTABLE — 汇流汇总表（逐串明细表 / 按逆变器精简汇总表 + CSV 导出）
;;; ============================================================================
(defun c:PVTABLE (/ *error* old-cmdecho undo-started
                    flt ss n i recs rec ans wp-override tbl-style out-mode
                    ins-pt csv-path def-csv tot-cnt tot-kw tot-jmp tot-lead tot-dc
                    max-vd over-vd-cnt tray-ref wp vd)

  (defun *error* (msg)
    (while (> (getvar "CMDACTIVE") 0) (command))
    (if undo-started (pv:end-undo))
    (if old-cmdecho (setvar "CMDECHO" old-cmdecho))
    (if (and msg (not (member msg '("Function cancelled" "quit / exit abort"))))
      (princ (strcat "\n[错误] " msg))
      (princ "\n汇总表操作已取消。")
    )
    (princ)
  )

  (setq old-cmdecho (getvar "CMDECHO") undo-started nil)
  (pv:init-layers)
  (princ "\n=== 光伏组串及逆变器汇流汇总表 (PVTABLE) ===")
  (princ "\n请框选需要汇总的组串线 (直接回车自动汇总全图所有组串): ")

  (setq flt '((0 . "LWPOLYLINE") (8 . "PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D"))
        ss  (ssget flt))
  (if (not ss)
    (progn
      (setq ss (ssget "_X" flt))
      (if ss (princ "\n(已自动获取全图所有组串线)"))
    )
  )

  (if (not ss)
    (princ "\n[提示] 图纸中未找到组串线，请先运行 PVSTRING 完成组串接线。")
    (progn
      (setq n (sslength ss) i 0 recs nil)
      (while (< i n)
        (setq recs (cons (pv:read-string-record (ssname ss i) (1+ i)) recs)
              i (1+ i))
      )
      ;; 按逆变器名称 + 组串编号自然升序排列（支持 1#INV..10#INV 正确顺序）
      (setq recs
        (pv:merge-sort recs
          '(lambda (a b)
             (if (= (nth 0 a) (nth 0 b))
               (pv:natural-lt (nth 1 a) (nth 1 b))
               (pv:natural-lt (nth 0 a) (nth 0 b))
             )
           )
        )
      )
      (princ (strcat "\n共读取到 " (itoa (length recs)) " 条组串记录。"))

      ;; 1. 选择汇总表样式（逐串明细 / 按逆变器精简汇总）
      (initget "D I")
      (setq tbl-style (getkword (strcat "\n汇总表样式 [逐串明细表(D)/按逆变器精简汇总表(I)] <" *PV-TBL-STYLE* ">: ")))
      (if tbl-style (setq *PV-TBL-STYLE* tbl-style))

      ;; 2. 确认直流线缆余量系数及功率口径
      (setq ans (getreal (strcat "\n直流线缆余量系数 (1.0=净长, 1.05=含5%余量) <" (rtos *PV-CABLE-K* 2 2) ">: ")))
      (if (and ans (> ans 0.0)) (setq *PV-CABLE-K* ans))

      (setq wp-override nil)
      (setq ans (getreal (strcat "\n统一按单块功率 Wp 核算 (直接回车沿用各串记录值 " (rtos *PV-MOD-WP* 2 0) "Wp): ")))
      (if (and ans (> ans 0.0))
        (setq *PV-MOD-WP* ans wp-override ans)
      )

      ;; 3. 选择输出方式
      (initget "T C B")
      (setq out-mode (getkword "\n输出方式 [绘制CAD汇总表(T)/导出CSV表格(C)/两者同时生成(B)] <B>: "))
      (if (null out-mode) (setq out-mode "B"))

      ;; 4. 绘制 CAD 汇总表
      (if (or (= out-mode "T") (= out-mode "B"))
        (progn
          (setq ans (getreal (strcat "\nCAD 表格文字高度 (mm) <" (rtos *PV-TBL-H* 2 0) ">: ")))
          (if (and ans (> ans 0.0)) (setq *PV-TBL-H* ans))
          (setq ins-pt (getpoint "\n请点选 CAD 汇总表左上角插入点: "))
          (if ins-pt
            (progn
              (setq ins-pt (trans ins-pt 1 0))
              (setvar "CMDECHO" 0)
              (pv:begin-undo)
              (setq undo-started T)
              (if (= *PV-TBL-STYLE* "I")
                (pv:draw-cad-inv-table ins-pt *PV-TBL-H* recs *PV-CABLE-K* wp-override)
                (pv:draw-cad-table     ins-pt *PV-TBL-H* recs *PV-CABLE-K* wp-override)
              )
              (pv:end-undo)
              (setq undo-started nil)
              (setvar "CMDECHO" old-cmdecho)
              (princ (strcat "\n[OK] 已在 PV_TABLE 图层生成 CAD "
                             (if (= *PV-TBL-STYLE* "I") "逆变器精简汇总表。" "组串汇流明细表。")))
            )
            (princ "\n[提示] 未指定插入点，已跳过 CAD 表格绘制。")
          )
        )
      )

      ;; 5. 导出 CSV 表格文件
      (if (or (= out-mode "C") (= out-mode "B"))
        (progn
          (setq def-csv  (if (= *PV-TBL-STYLE* "I") "PV_Inverter_Summary.csv" "PV_String_Summary.csv")
                csv-path (getfiled "保存光伏汇总表 (CSV)" def-csv "csv" 1))
          (if csv-path
            (if (if (= *PV-TBL-STYLE* "I")
                  (pv:export-inv-csv csv-path recs *PV-CABLE-K* wp-override)
                  (pv:export-csv     csv-path recs *PV-CABLE-K* wp-override))
              (progn
                (princ (strcat "\n[OK] 已导出全中文 CSV 汇总表: " csv-path))
                (initget "Y N")
                (setq ans (getkword "\n是否立即用 Excel 打开该 CSV 文件？[是(Y)/否(N)] <Y>: "))
                (if (or (null ans) (= ans "Y"))
                  (pv:open-win-file csv-path)
                )
              )
              (princ "\n[错误] 无法写入 CSV 文件，请检查目录写入权限。")
            )
            (princ "\n[提示] 已取消 CSV 导出。")
          )
        )
      )

      ;; 6. 命令行同步输出工程采购精简汇总（含压降校核与桥架参考）
      (setq tot-cnt 0 tot-kw 0.0 tot-jmp 0.0 tot-lead 0.0 tot-dc 0.0 max-vd 0.0 over-vd-cnt 0)
      (foreach rec recs
        (setq wp       (if wp-override wp-override (nth 4 rec))
              vd       (if (nth 14 rec) (nth 14 rec) 0.0)
              tot-cnt  (+ tot-cnt  (nth 3 rec))
              tot-kw   (+ tot-kw   (/ (* (nth 3 rec) wp) 1000.0))
              tot-jmp  (+ tot-jmp  (nth 5 rec))
              tot-lead (+ tot-lead (+ (nth 6 rec) (nth 7 rec)))
              tot-dc   (+ tot-dc   (pv:rec-dc-total rec *PV-CABLE-K*)))
        (if (> vd max-vd) (setq max-vd vd))
        (if (> vd 1.50)   (setq over-vd-cnt (1+ over-vd-cnt)))
      )
      (setq tray-ref (pv:recommend-tray-size (* 2 (length recs)) *PV-CABLE-AREA*))
      (princ "\n==============================================")
      (princ (strcat "\n[PVTABLE 汇总] 组串: " (itoa (length recs)) " 串 (" (itoa (* 2 (length recs))) " 根直流线) | 组件: " (itoa tot-cnt)
                     " 块 | 总容量: " (rtos tot-kw 2 2) " kWp"))
      (princ (strcat "\n  串内跳线净长: " (rtos tot-jmp 2 1) " m | 首尾双极引出净长: " (rtos tot-lead 2 1) " m"))
      (princ (strcat "\n  光伏直流电缆采购估算总长 (含系数 " (rtos *PV-CABLE-K* 2 2) ", 1x" (pv:fmt-kw *PV-CABLE-AREA*) "mm2): " (rtos tot-dc 2 1) " m"))
      (princ (strcat "\n  最大直流压降: " (rtos max-vd 2 2) "%"
                     (if (> over-vd-cnt 0) (strcat " [警告: " (itoa over-vd-cnt) " 串超过 1.5%]") " (满足 <=1.5%)")
                     " | 全汇总干线参考桥架: " (car tray-ref) " mm"))
      (princ "\n==============================================\n")
    )
  )
  (princ)
)


;;; ============================================================================
;;; 命令 4: PVSTAT — 光伏排布与组串装机容量统计
;;; ============================================================================
(defun c:PVSTAT (/ flt ss i n e etype n-mod n-str ans kw)
  (princ "\n=== 光伏装机容量与组串统计 (PVSTAT) ===")
  (princ "\n请框选统计区域 (直接回车统计全图): ")
  (setq flt
    '((-4 . "<OR")
      (-4 . "<AND") (0 . "INSERT") (8 . "PV_MODULE") (-4 . "AND>")
      (-4 . "<AND") (0 . "LWPOLYLINE") (8 . "PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D") (-4 . "AND>")
      (-4 . "OR>"))
  )
  (setq ss (ssget flt))
  (if (not ss)
    (progn
      (setq ss (ssget "_X" flt))
      (princ "\n(已自动切换为全图统计)")
    )
  )
  (setq n-mod 0 n-str 0)
  (if ss
    (progn
      (setq n (sslength ss) i 0)
      (while (< i n)
        (setq e (ssname ss i)
              etype (cdr (assoc 0 (entget e))))
        (if (= etype "INSERT")
          (setq n-mod (1+ n-mod))
          (setq n-str (1+ n-str))
        )
        (setq i (1+ i))
      )
    )
  )
  (setq ans (getreal (strcat "\n单块组件标称功率 Wp <" (rtos *PV-MOD-WP* 2 0) ">: ")))
  (if (and ans (> ans 0.0)) (setq *PV-MOD-WP* ans))
  (setq kw (/ (* n-mod *PV-MOD-WP*) 1000.0))
  (princ "\n==============================================")
  (princ (strcat "\n  光伏组件总数 : " (itoa n-mod) " 块"))
  (princ (strcat "\n  组串回路总数 : " (itoa n-str) " 串"))
  (princ (strcat "\n  单块组件功率 : " (rtos *PV-MOD-WP* 2 0) " Wp"))
  (princ (strcat "\n  总装机容量   : " (rtos kw 2 2) " kWp (" (rtos (/ kw 1000.0) 2 4) " MWp)"))
  (princ "\n==============================================\n")
  (princ)
)


;;; ============================================================================
;;; 命令 5: PVCLEAN — 一键清理组串接线、标注与汇总表（便于反复调参）
;;; ============================================================================
(defun c:PVCLEAN (/ mode ss i n old-cmdecho)
  (initget "S T A")
  (setq mode (getkword "\n清理范围 [仅清组串线与标注(S)/仅清汇总表(T)/全部清理含组件(A)] <S>: "))
  (if (null mode) (setq mode "S"))
  (cond
    ((= mode "T")
     (setq ss (ssget "_X" '((8 . "PV_TABLE"))))
    )
    ((= mode "S")
     (setq ss (ssget "_X" '((8 . "PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D,PV_LABEL,PV_INVERTER,PV_DC_POS,PV_DC_NEG,PV_INVERTER_LINE,PV_TABLE"))))
    )
    (T
     (setq ss (ssget "_X" '((8 . "PV_MODULE,PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D,PV_LABEL,PV_INVERTER,PV_DC_POS,PV_DC_NEG,PV_INVERTER_LINE,PV_TABLE"))))
    )
  )
  (if ss
    (progn
      (setq old-cmdecho (getvar "CMDECHO"))
      (setvar "CMDECHO" 0)
      (pv:begin-undo)
      (setq n (sslength ss) i 0)
      (while (< i n)
        (entdel (ssname ss i))
        (setq i (1+ i))
      )
      (pv:end-undo)
      (setvar "CMDECHO" old-cmdecho)
      (princ (strcat "\n[PVCLEAN] 已清理 " (itoa n) " 个对象。"))
    )
    (princ "\n[PVCLEAN] 未找到可清理的光伏辅助图元。")
  )
  (princ)
)


;;; ============================================================================
;;; 命令 6: PVHR — 一键切换组串至逆变器汇流线显示/隐藏 (PV_DC_POS / PV_DC_NEG / PV_INVERTER_LINE)
;;; ============================================================================
(defun c:PVHR (/ ref-ent ref-ed ref-col hide-p lyr-nm lent ed col-pair col new-col old-cmdecho)
  (pv:set-layer-style "PV_DC_POS" 10 "Continuous")
  (pv:set-layer-style "PV_DC_NEG" 130 (if *PV-NEG-DASHED* "DASHED" "Continuous"))
  (pv:set-layer-style "PV_INVERTER_LINE" 190 "Continuous")
  (setq ref-ent (tblobjname "LAYER" "PV_DC_POS")
        ref-ed  (if ref-ent (entget ref-ent) nil)
        ref-col (if (and ref-ed (assoc 62 ref-ed)) (cdr (assoc 62 ref-ed)) 1)
        ;; 若正极层当前开启(>0)则统一隐藏，否则统一显示
        hide-p  (> ref-col 0))
  (foreach lyr-nm '("PV_DC_POS" "PV_DC_NEG" "PV_INVERTER_LINE")
    (setq lent (tblobjname "LAYER" lyr-nm))
    (if lent
      (progn
        (setq ed       (entget lent)
              col-pair (assoc 62 ed)
              col      (if col-pair (abs (cdr col-pair)) 7)
              new-col  (if hide-p (- col) col))
        (entmod (subst (cons 62 new-col) col-pair ed))
      )
    )
  )
  (vl-catch-all-apply 'vla-Regen (list (pv:win-doc) (if (boundp 'acActiveViewport) acActiveViewport 0)))
  (if hide-p
    (princ "\n[PVHR] 已隐藏全部汇流线 (PV_DC_POS / PV_DC_NEG / PV_INVERTER_LINE 图层已关闭)。")
    (princ "\n[PVHR] 已显示全部汇流线 (PV_DC_POS / PV_DC_NEG / PV_INVERTER_LINE 图层已开启)。")
  )
  (princ)
)


;;; ============================================================================
;;; 命令 7: PVCALC — 直流电缆算量、压降校核与桥架选型详细计算书 (支持实测复核/导出文档/CAD表格)
;;; ============================================================================
(defun c:PVCALC (/ *error* old-cmdecho undo-started
                   flt ss n i recs hr-ss hr-n hr-i hr-routes max-cables
                   res ins-pt ans calc-items rec calc-params)

  (defun *error* (msg)
    (while (> (getvar "CMDACTIVE") 0) (command))
    (if undo-started (pv:end-undo))
    (if old-cmdecho (setvar "CMDECHO" old-cmdecho))
    (if (and msg (not (member msg '("Function cancelled" "quit / exit abort"))))
      (princ (strcat "\n[错误] " msg))
      (princ "\n计算书命令已取消。")
    )
    (princ)
  )

  (setq old-cmdecho (getvar "CMDECHO") undo-started nil)
  (pv:init-layers)
  (princ "\n=== 光伏直流电缆算量、压降校核与桥架选型计算书 (PVCALC) ===")
  (princ "\n请框选需要纳入计算书的组串线 (直接回车自动读取全图所有组串): ")

  (setq flt '((0 . "LWPOLYLINE") (8 . "PV_STRING_A,PV_STRING_B,PV_STRING_C,PV_STRING_D"))
        ss  (ssget flt))
  (if (not ss)
    (progn
      (setq ss (ssget "_X" flt))
      (if ss (princ "\n(已自动获取全图所有组串线)"))
    )
  )

  (if (not ss)
    (princ "\n[提示] 图纸中未找到组串线，请先运行 PVSTRING 完成组串接线。")
    (progn
      (setq n (sslength ss) i 0 recs nil)
      (while (< i n)
        (setq recs (cons (pv:read-string-record (ssname ss i) (1+ i)) recs)
              i (1+ i))
      )
      (setq recs
        (pv:merge-sort recs
          '(lambda (a b)
             (if (= (nth 0 a) (nth 0 b))
               (pv:natural-lt (nth 1 a) (nth 1 b))
               (pv:natural-lt (nth 0 a) (nth 0 b))
             )
           )
        )
      )

      ;; 扫描图上实绘汇流线估算主通道最大并发根数（用于桥架精确选型）
      (setq hr-routes nil
            hr-ss (ssget "_X" '((0 . "LWPOLYLINE") (8 . "PV_DC_POS,PV_DC_NEG,PV_INVERTER_LINE"))))
      (if hr-ss
        (progn
          (setq hr-n (sslength hr-ss) hr-i 0)
          (while (< hr-i hr-n)
            (setq hr-routes (cons (pv:get-lwpoly-pts (ssname hr-ss hr-i)) hr-routes)
                  hr-i (1+ hr-i))
          )
        )
      )
      (setq max-cables (if hr-routes (pv:tally-channel-traffic hr-routes) (* 2 (length recs))))
      (if (< max-cables 2) (setq max-cables (* 2 (length recs))))

      (setq res (pv:show-cable-calc-dialog "ACTUAL" recs 0.0 0.0 max-cables))
      (if (= res "CAD_TABLE")
        (progn
          (setq ans (getreal (strcat "\nCAD 计算书表格文字高度 (mm) <" (rtos *PV-TBL-H* 2 0) ">: ")))
          (if (and ans (> ans 0.0)) (setq *PV-TBL-H* ans))
          (setq ins-pt (getpoint "\n请点选 CAD 计算书表格左上角插入点: "))
          (if ins-pt
            (progn
              (setq ins-pt (trans ins-pt 1 0)
                    calc-items nil)
              (foreach rec recs
                (setq calc-items
                  (cons (list (nth 1 rec) (nth 3 rec) (nth 13 rec) (nth 5 rec) (nth 6 rec) (nth 7 rec))
                        calc-items))
              )
              (setq calc-items  (reverse calc-items)
                    calc-params (list *PV-CABLE-POS* *PV-CABLE-NEG* *PV-CABLE-BEND* *PV-MIN-JUMPER*
                                      *PV-ADJ-ROW-ADD* *PV-CROSS-ADD* *PV-END-DROP* *PV-CABLE-K*
                                      *PV-CABLE-AREA* *PV-CABLE-TEMP* *PV-MOD-VMP* *PV-MOD-IMP*
                                      *PV-HR-PN-GAP* *PV-HR-BUNDLE-GAP* *PV-CALC-REF-DIST*))
              (setvar "CMDECHO" 0)
              (pv:begin-undo)
              (setq undo-started T)
              (pv:draw-cad-calc-table ins-pt *PV-TBL-H* "ACTUAL" calc-items calc-params max-cables)
              (pv:end-undo)
              (setq undo-started nil)
              (setvar "CMDECHO" old-cmdecho)
              (princ "\n[OK] 已在 PV_TABLE 图层生成全中文「直流电缆算量与压降计算书」表格。")
            )
            (princ "\n[提示] 未指定插入点，已跳过 CAD 表格绘制。")
          )
        )
      )
      ;; 若用户更改了负极虚线开关，立即刷新图层样式
      (pv:init-layers)
    )
  )
  (princ)
)


;;; ============================================================================
;;; 命令 8: PVTOP — 一键置顶全图所有光伏遮罩文字与逆变器圆标 (ActiveX 毫秒级)
;;; ============================================================================
(defun c:PVTOP (/ ss-mid ss-top mid-list top-list i n)
  (pv:ensure-zh-style)
  (setq mid-list nil top-list nil)
  ;; 中层: 逆变器加粗圆标、正负极圆、概览/标牌边框
  (setq ss-mid (ssget "_X"
                 '((-4 . "<OR")
                   (-4 . "<AND") (0 . "LWPOLYLINE") (8 . "PV_INVERTER,PV_LABEL") (-4 . "AND>")
                   (-4 . "<AND") (0 . "CIRCLE")     (8 . "PV_INVERTER,PV_LABEL") (-4 . "AND>")
                   (-4 . "OR>"))))
  (if ss-mid
    (progn
      (setq n (sslength ss-mid) i 0)
      (while (< i n)
        (setq mid-list (cons (ssname ss-mid i) mid-list)
              i (1+ i))
      )
    )
  )
  ;; 顶层: 全部光伏文字标注 (MTEXT / TEXT)
  (setq ss-top (ssget "_X" '((0 . "MTEXT,TEXT") (8 . "PV_LABEL,PV_INVERTER,PV_TABLE"))))
  (if ss-top
    (progn
      (setq n (sslength ss-top) i 0)
      (while (< i n)
        (setq top-list (cons (ssname ss-top i) top-list)
              i (1+ i))
      )
    )
  )
  (if (or mid-list top-list)
    (progn
      (pv:begin-undo)
      (if mid-list (pv:move-ents-to-top mid-list))
      (if top-list (pv:move-ents-to-top top-list))
      (pv:end-undo)
      (princ (strcat "\n[PVTOP] 已通过 ActiveX 一键置顶 " (itoa (length mid-list))
                     " 个圆标/边框及 " (itoa (length top-list)) " 个光伏标注文字。"))
    )
    (princ "\n[PVTOP] 当前图纸中未找到光伏标注图元。")
  )
  (princ)
)


;;; ============================================================================
;;; 加载提示
;;; ============================================================================
(princ "\n[PVDesignHelper_Win2020.lsp 已加载 | Win11+CAD2020 GBK 极速专版] 命令: PVINIT(图层/字体) | PVARRAY(排组件) | PVSTRING(组串) | PVTOP(一键置顶文字) | PVCALC(计算书) | PVHR(汇流线显隐) | PVTABLE(汇总表/CSV) | PVSTAT(统计) | PVCLEAN(清理)")
(princ)
