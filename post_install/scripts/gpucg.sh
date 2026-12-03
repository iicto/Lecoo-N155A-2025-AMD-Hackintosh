#!/bin/sh
# gpucg: 启用 Radeon 780M (GC 11.0.1) 时钟门控，补充 nullarc 复位默认值后的精细省电控制
# 用法: gpucg.sh status|mgcg|cgcg|all|off
P=/Users/Shared/gpu/phxctl/phxctl
SAFE=0xA980; OVR=0xEC48; CGCG=0xEC49; CGCG3D=0xECC5; POLL=0x21C2; INT0=0x306A; SDMA=0x12BC
rd() { $P regs $1 | awk '{print $2}'; }
wr() { $P wreg $1 $2 >/dev/null; }
safe_enter() { wr $SAFE 0x3; i=0; while [ $i -lt 50 ]; do v=$(rd $SAFE); [ $(( v & 1 )) -eq 0 ] && return 0; i=$((i+1)); done; echo "safe mode: no ack ($v)"; return 1; }
safe_exit() { wr $SAFE 0x1; }
status() { for r in $SAFE $OVR $CGCG $CGCG3D $POLL $INT0 $SDMA; do printf "%s=%s " $r $(rd $r); done; echo; }
mgcg() { v=$(rd $OVR); wr $OVR $(printf "0x%x" $(( v & ~0x726 ))); }          # 开启 MGCG / FGCG 时钟门控
cgcg() {
  v=$(rd $OVR); wr $OVR $(printf "0x%x" $(( v & ~0x98 )))                     # 关闭 CGCG / CGLS / 3D 覆盖限制
  v=$(rd $CGCG);   wr $CGCG   $(printf "0x%x" $(( (v & ~0x07FFFFFC) | (0x36 << 8) | (0xF << 2) | 0x3 )))
  v=$(rd $CGCG3D); wr $CGCG3D $(printf "0x%x" $(( (v & ~0x07FFFFFC) | (0x36 << 8) | (0xF << 2) | 0x3 )))
  wr $POLL 0x00900100
  v=$(rd $INT0); wr $INT0 $(printf "0x%x" $(( v | 0x003C0000 )))
  v=$(rd $SDMA); wr $SDMA $(printf "0x%x" $(( v | 0x2 )))
}
off() {
  v=$(rd $CGCG);   wr $CGCG   $(printf "0x%x" $(( v & ~0x3 )))
  v=$(rd $CGCG3D); wr $CGCG3D $(printf "0x%x" $(( v & ~0x3 )))
  v=$(rd $INT0); wr $INT0 $(printf "0x%x" $(( v & ~0x003C0000 )))
  v=$(rd $SDMA); wr $SDMA $(printf "0x%x" $(( v & ~0x2 )))
  v=$(rd $OVR); wr $OVR $(printf "0x%x" $(( v | 0x7BE )))
}
case "$1" in
  status) status ;;
  mgcg) safe_enter || exit 1; mgcg; safe_exit; status ;;
  cgcg) safe_enter || exit 1; cgcg; safe_exit; status ;;
  all)  safe_enter || exit 1; cgcg; mgcg; safe_exit; status ;;
  off)  safe_enter || exit 1; off; safe_exit; status ;;
  *) echo "用法: $0 status|mgcg|cgcg|all|off"; exit 2 ;;
esac
