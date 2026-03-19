# 画像素材対応表

このフォルダには、月あかりの収穫祭で使用する仮画像素材を配置しています。
元画像は `/Volumes/DATA/ネットから拾い画像/月あかり` にあり、ゲーム側では英数字スネークケース名を使います。

## backgrounds

- `bg_square_day.png` ← `背景＿広場その１.png`
- `bg_square_festival_night.png` ← `背景＿広場お祭り.png`
- `bg_forest_entrance.png` ← `背景＿森の入口.png`
- `bg_forest_glow_moss.png` ← `背景＿森、光苔.png`
- `bg_forest_moonflower.png` ← `背景＿月見花.png`
- `bg_tree_hill.png` ← `背景＿大樹の丘.png`
- `bg_blacksmith.png` ← `背景＿鍛冶屋.png`
- `bg_shop.png` ← `背景＿雑貨屋.png`
- `bg_roan_house.png` ← `背景＿ロアンの家.png`
- `bg_well.png` ← `背景＿井戸.png`

## characters

- `ch_riku_sheet.png` ← `リク、キャラ.png`
- `ch_mina_sheet.png` ← `ミナ、キャラ.png`
- `ch_yuna_sheet.png` ← `ユナ、キャラ.png`
- `ch_touma_sheet.png` ← `トウマ、キャラ.png`
- `ch_halton_sheet.png` ← `村長、キャラ.png`
- `ch_marnya_sheet.png` ← `雑貨屋マーニャ、キャラ.png`
- `ch_goldo_sheet.png` ← `鍛冶屋、キャラ.png`
- `ch_roan_sheet.png` ← `爺さん、キャラ.png`
- `ch_poporu_sheet.png` ← `妖精ポポル、キャラ.png`

## ui

- `title_bg.png` ← `タイトル背景.png`
- `title_logo.png` ← `タイトルロゴ.png`

## 運用メモ

- 既存シーンでは、まず `TextureRect` で安全に背景表示し、UI はその上に重ねています。
- 見た目調整は最小限です。比率ずれや見切れは後段で調整します。
- 既存の日本語ファイル名画像は残っていても問題ありません。新規差し込みは上の英数字名を使ってください。
