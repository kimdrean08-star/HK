;/*
;===========================================
;  FindText - Capture screen image into text and then find it
;  https://www.autohotkey.com/boards/viewtopic.php?f=83&t=116471
;
;  Author  : FeiYue
;  Version : 10.2
;  Date    : 2026-02-22
;===========================================
;*/

;===== Copy The Following Functions To Your Own Code Just once =====

FindText(args*)
{
  static obj:=FindTextClass()
  return !args.Length ? obj : obj.FindText(args*)
}

Class FindTextClass
{  ;// Class Begin

Floor(i) => IsNumber(i) ? i+0 : 0

__New()
{
  this.bits:={ Scan0: 0, hBM: 0, oldzw: 0, oldzh: 0 }
  this.bind:={ id: 0, mode: 0, oldStyle: 0 }
  this.Lib:=Map()
  this.Cursor:=0
}

__Delete()
{
  Try if (this.bits.hBM)
    DllCall("DeleteObject", "Ptr",this.bits.hBM)
}

New()
{
  return FindTextClass()
}

help()
{
return "
(
;--------------------------------
;  FindText - Capture screen image into text and then find it
;  Version : 10.2  (2026-02-22)
;--------------------------------
)"
}

FindText(&OutputX:="", &OutputY:=""
  , x1:=0, y1:=0, x2:=0, y2:=0, err1:=0, err0:=0, text:=""
  , ScreenShot:=1, FindAll:=1, JoinText:=0, offsetX:=20, offsetY:=10
  , dir:=0, zoomW:=1, zoomH:=1)
{
  if IsSet(OutputX) && (OutputX ~= "i)^\s*wait[10]?\s*$")
  {
    found:=!InStr(OutputX,"0"), v:=StrSplit((OutputY ?? 0) ",", ",")
    , time:=this.Floor(v[1]), StableTime:=this.Floor(v[2])
    , timeout:=A_TickCount+Round(time*1000), OutputX:=""
    Loop
    {
      ok:=this.FindText(,, x1, y1, x2, y2, err1, err0, text, ScreenShot
        , FindAll, JoinText, offsetX, offsetY, dir, zoomW, zoomH)
      if (found && ok)
      {
        if (StableTime)
        {
          Sleep StableTime*1000
          if !this.FindText(,, (v:=ok[1]).1, v.2, v.1+v.3-1, v.2+v.4-1, err1, err0
          , text, ScreenShot, FindAll, JoinText, offsetX, offsetY, dir, zoomW, zoomH)
            Continue
        }
        OutputX:=ok[1].x, OutputY:=ok[1].y, this.ok:=ok
        return ok
      }
      if (!found && !ok)
        return 1
      if (time>=0 && A_TickCount>=timeout)
        Break
      Sleep 50
    }
    return 0
  }
  x1:=this.Floor(x1), y1:=this.Floor(y1), x2:=this.Floor(x2), y2:=this.Floor(y2)
  if (x1=0 && y1=0 && x2=0 && y2=0)
    n:=150000, x:=y:=-n, w:=h:=2*n
  else
    x:=Min(x1,x2), y:=Min(y1,y2), w:=Abs(x2-x1)+1, h:=Abs(y2-y1)+1
  bits:=this.GetBitsFromScreen(&x,&y,&w,&h,ScreenShot,&zx,&zy), x-=zx, y-=zy
  , this.ok:=0, info:=[]
  Loop Parse, text, "|"
    if IsObject(j:=this.PicInfo(A_LoopField))
      info.Push(j)
  if (w<1 || h<1 || !(num:=info.Length) || !bits.Scan0)
  {
    return 0
  }
  arr:=[], info2:=Map(), k:=0, s:=""
  , mode:=(IsObject(JoinText) ? 2 : JoinText ? 1 : 0)
  For i,j in info
  {
    k:=Max(k, (j[7]=5 && j[8]!=2 ? j[9] : j[2]*j[3]))
    if (mode)
      v:=(mode=1 ? i : j[10]) . "", s.="|" v
      , (v!="") && ((!info2.Has(v) && info2[v]:=[]), info2[v].Push(j))
  }
  sx:=x, sy:=y, sw:=w, sh:=h, (mode=1 && JoinText:=[s])
  , allpos_max:=(FindAll || JoinText ? 10000:1)
  , s1:=Buffer(k*4), s0:=Buffer(k*4)
  , ss:=Buffer((sw+2)*(sh+4)), allpos:=Buffer(allpos_max*8)
  , ini:={ sx:sx, sy:sy, sw:sw, sh:sh, zx:zx, zy:zy
  , mode:mode, bits:bits, ss:ss.Ptr, s1:s1.Ptr, s0:s0.Ptr
  , allpos:allpos.Ptr, allpos_max:allpos_max
  , err1:err1, err0:err0, zoomW:zoomW, zoomH:zoomH }
  Loop 2
  {
    if (err1=0 && err0=0) && (num>1 || A_Index>1)
      ini.err1:=err1:=0.05, ini.err0:=err0:=0.05
    if (!JoinText)
    {
      For i,j in info
      Loop this.PicFind(ini, j, dir, sx, sy, sw, sh)
      {
        v:=NumGet(allpos,4*A_Index-4,"uint"), x:=(v&0xFFFF)+zx, y:=(v>>16)+zy
        , w:=Floor(j[2]*zoomW), h:=Floor(j[3]*zoomH)
        , arr.Push({1:x, 2:y, 3:w, 4:h, x:x+w//2, y:y+h//2, id:j[10]})
        if (!FindAll)
          Break 3
      }
    }
    else
    For k,v in JoinText
    {
      v:=StrSplit(Trim(RegExReplace(v, "\s*\|[|\s]*", "|"), "|")
      , (InStr(v,"|")?"|":""), " `t")
      , this.JoinText(arr, ini, info2, v, 1, offsetX, offsetY
      , FindAll, dir, 0, 0, 0, sx, sy, sw, sh)
      if (!FindAll && arr.Length)
        Break 2
    }
    if (err1!=0 || err0!=0 || arr.Length || info[1][4] || info[1][7]=5)
      Break
  }
  if (arr.Length)
  {
    OutputX:=arr[1].x, OutputY:=arr[1].y, this.ok:=arr
    return arr
  }
  return 0
}

JoinText(arr, ini, info2, text, index, offsetX, offsetY
  , FindAll, dir, minX, minY, maxY, sx, sy, sw, sh)
{
  if !(Len:=text.Length) || !info2.Has(key:=text[index])
    return 0
  zoomW:=ini.zoomW, zoomH:=ini.zoomH, mode:=ini.mode
  For i,j in info2[key]
  if (mode!=2 || key==j[10])
  Loop ok:=this.PicFind(ini, j, dir, sx, sy, (index=1 ? sw
  : Min(sx+offsetX+Floor(j[2]*zoomW),ini.sx+ini.sw)-sx), sh)
  {
    if (A_Index=1)
    {
      pos:=[], p:=ini.allpos-4
      Loop ok
        pos.Push(NumGet(p+=4,"uint"))
    }
    v:=pos[A_Index], x:=v&0xFFFF, y:=v>>16
    , w:=Floor(j[2]*zoomW), h:=Floor(j[3]*zoomH)
    , (index=1 && (minX:=x, minY:=y, maxY:=y+h))
    , minY1:=Min(y, minY), maxY1:=Max(y+h, maxY), sx1:=x+w
    if (index<Len)
    {
      sy1:=Max(minY1-offsetY, ini.sy)
      , sh1:=Min(maxY1+offsetY, ini.sy+ini.sh)-sy1
      if this.JoinText(arr, ini, info2, text, index+1, offsetX, offsetY
      , FindAll, 5, minX, minY1, maxY1, sx1, sy1, 0, sh1)
      && (index>1 || !FindAll)
        return 1
    }
    else
    {
      comment:=""
      For k,v in text
        comment.=(mode=2 ? v : info2[v][1][10])
      x:=minX+ini.zx, y:=minY1+ini.zy, w:=sx1-minX, h:=maxY1-minY1
      , arr.Push({1:x, 2:y, 3:w, 4:h, x:x+w//2, y:y+h//2, id:comment})
      if (index>1 || !FindAll)
        return 1
    }
  }
  return 0
}

PicFind(ini, j, dir, sx, sy, sw, sh)
{
  static MyFunc:=""
  if (!MyFunc)
  {
    x32:="VVdWU4HsmAAAAIuEJAABAACLtCQEAQAAg7wkrAAAAAWNBLCJRCRAD4QqBQAAi4Qk"
    . "8AAAAIXAD46wEQAAMf@HRCQIAAAAADHtiTwki7wk7AAAAMdEJBgAAAAAx0QkDAAA"
    . "AACLhCToAAAAi0wkDDH2MdsByIX@iUQkBH876Y4AAAAPr4Qk1AAAAInBifCZ9@8B"
    . "wYtEJASAPBgxdEyLhCTkAAAAg8MBA7QkCAEAAIkMqIPFATnfdFSLBCSZ97wk8AAA"
    . "AIO8JKwAAAAEdbUPr4QkwAAAAInBifCZ9@+NDIGLRCQEgDwYMXW0i0QkGIuUJOAA"
    . "AACDwwEDtCQIAQAAiQyCg8ABOd+JRCQYdawBfCQMg0QkCAGLjCQMAQAAi0QkCAEM"
    . "JDmEJPAAAAAPhTT@@@+LRCQYiWwkOA+vhCT0AAAAwfgKiUQkMIuEJPgAAAAPr8XB"
    . "+AqJRCREg7wkrAAAAAQPhPQEAACLhCTcAAAAA4Qk1AAAAIu0JMwAAACJRCQoi4Qk"
    . "wAAAAA+vhCTQAAAAjSywi4Qk1AAAAIu0JMAAAAD32IO8JKwAAAABjQSGiUQkNA+E"
    . "7wQAAIO8JKwAAAACD4TnCQAAg7wkrAAAAAMPhH0NAACLrCT8AAAAhe0PhWYHAACL"
    . "RCQoiYQk3AAAAIt0JBiLTCQwuAAAAAA5zg9Pxot0JEQ5dCQ4iUQkGH8Ix0QkOAAA"
    . "AACLvCTUAAAAi6wk2AAAACu8JAgBAAArrCQMAQAAg7wkuAAAAAkPhJQAAACLhCS4"
    . "AAAAg+gBg@gHD4flAgAAg@gDiUQkXA+O4AIAAMdEJEwAAAAAx0QkDAAAAAA7fCRM"
    . "x0QkVAAAAAAPjOAAAAA7bCRUD4yvEAAAi0wkTIt0JFyJ+CnI98YCAAAAD0TBi0wk"
    . "VInCiegpyPfGAQAAAA9EwYP+A4nRD0@ID0@CiUwkCIlEJATpfA8AAJCNtCYAAAAA"
    . "ifiNVQHHRCRwAAAAAMHoH8dEJGwBAAAAx0QkWAAAAAAB+MdEJGQAAAAAx0QkDAAA"
    . "AADR+IlEJASJ6MHoHwHo0fiJRCQIjUcBicYPr@I50A9MwoPACIm0JIgAAACJxg+v"
    . "8Im0JIwAAACLtCSIAAAAOXQkcH0Zi7QkjAAAADl0JGTHRCRoAAAAAA+MuQUAAIuc"
    . "JAABAACF2w+EKwgAAIuEJAwBAAAPr4QkCAEAAIP4AQ+EEwgAAIuMJLgAAACFyQ+F"
    . "cAEAAItEJAyD+AEPjmMBAACLdCRAi5wkAAEAAIPoATHtiUQkEMdEJAQAAAAAiSwk"
    . "jX4Ei0QkBIsMJIs3i0QDBIXJiUQkCInIeDeLT@w5zg+DmQgAAIn6jWv86w6NdCYA"
    . "g+oEi0r8Oc5zF4kKi0yFBIlMgwSD6AGD+P915Lj@@@@@i0wkQIPAAYMEJAGDxwSD"
    . "RCQEBIk0gYt0JAiJNIOLBCQ7RCQQdYyLhCQIAQAAD6@AwfgCicWLhCQMAQAAD6@A"
    . "wfgCiUQkBIu0JAABAADHRCQIAAAAADHAkI20JgAAAACLfCQIiwy+iUwkEA+3+cHp"
    . "EIXAiQwkdC0x2422AAAAAIsMng+30Sn6D6@SOep9D8HpECsMJA+vyTtMJAR8EYPD"
    . "ATnDdduLfCQQiTyGg8ABg0QkCAGLfCQIO3wkDHWigcSYAAAAW15fXcJkAItEJAw5"
    . "hCQEAQAAD4@vDQAAi4QkDAEAAA+vhCQIAQAAg@gBD4SUBgAAi4QkCAEAAItUJAwP"
    . "r8DB+AKJxYuEJAwBAAAPr8DB+AKJRCQEMcCF0g+PJf@@@+uax0QkXAAAAACJ6MdE"
    . "JEwAAAAAif3HRCQMAAAAAInH6RX9@@8xwIO8JLAAAAACD5TAiUQkdA+EGAcAADHA"
    . "g7wksAAAAAEPlMCJRCR4i4QktAAAAIXAD4RDDwAAi7Qk4AAAAIuMJLQAAAAx7Yuc"
    . "JOgAAACLvCTkAAAAjQSOiUQkBIsLg8YEg8NYg8cEicjB6BAPr4QkDAEAAJn3vCTw"
    . "AAAAD6+EJMAAAACJBCQPt8EPr4QkCAEAAJn3vCTsAAAAixQkjQSCiUb8i0OsjURF"
    . "AIPFFolH@Dt0JAR1pouEJLQAAACJjCSwAAAAiUQkGIuEJPQAAAAPr4QktAAAAMH4"
    . "ColEJDCLhCToAAAAx0QkRAAAAADHRCQ4AAAAAIPACIlEJBDpkvv@@4uEJLAAAADB"
    . "6BAPr4QkDAEAAJn3vCTwAAAAD6+EJMAAAACJwQ+3hCSwAAAAD6+EJAgBAACZ97wk"
    . "7AAAAI0EgYmEJLAAAADpR@v@@4uEJPAAAADRpCS0AAAAD6+EJOwAAAADhCToAAAA"
    . "gTj@@@8AiUQkEA+WwA+2wIlEJCSLhCTYAAAAhcAPju36@@+LhCTUAAAAieqLbCQQ"
    . "x0QkLAAAAADHRCQ8AAAAAMHgAolEJFAxwIu8JNQAAACF@w+OKAEAAIu0JLwAAAAB"
    . "1gNUJFCJdCQUi3QkKAN0JDyJVCRIA5QkvAAAAIl0JByJVCQgi3wkFA+2dwIPtk8B"
    . "D7Y@iTQkiUwkBDH2iXwkCDm0JLQAAAAPhpkAAACLXLUAg8YCi0y1@InYD7bXD7bb"
    . "wegQK1QkBInfD7bAK3wkCCsEJIH5@@@@P3c4ixwkD6@SjRxYweILiVwkDIHDAAQA"
    . "AA+v2A+vw40cELj+BQAAK0QkDA+vxw+vxwHYOcFzMjHA642Jy8HrEA+22w+vwA+v"
    . "2znYd+oPtt0Pr9IPr9s52nfdD7bJifgPr8cPr8k5yHfOuAEAAAA7RCQki3QkHA+U"
    . "woNEJBQEg8YBg8IBi0wkFIhW@zlMJCCJdCQcD4UT@@@@i7wk1AAAAAF8JDyLVCRI"
    . "g0QkLAEDVCQ0i3QkLDm0JNgAAAAPha@+@@+LhCT8AAAAhcAPhHb5@@+DhCTMAAAA"
    . "AYuEJNQAAAAx7ccEJAAAAACJbCQEjXj@icaNtgAAAACF9n5Ni0QkBItcJCgxyYus"
    . "JNwAAAAx0gHDAcUPtgPrEoXJD7ZDAQ+EQA0AAA+2E4PDAQnQOfkPhBoMAAAPtlMB"
    . "CdCIRA0Ag8EBOc510wF0JASDBCQBiwQkOYQk2AAAAH+f6fT4@@+J+InvicWLdCRY"
    . "hfYPhRMKAACDbCQIAYNEJGgBg0QkZAGLVCRsOVQkaA+M7AgAAIt0JFiJ8IPgAQHC"
    . "ifCDwAGJVCRsg+ADiUQkWOnz+f@@i7wk2AAAAIOEJMwAAAABhf8PjxX@@@@pifj@"
    . "@4tcJHSJRCQohdsPhZILAACLRCQQi0wkFDHSiUQkNItEJDCFyYkEJA+EhQEAAIl8"
    . "JCCJbCQcideLtCTgAAAAi0QkKAMEvou0JLwAAAAPtnQGAol0JEiLtCS8AAAAD7ZM"
    . "BgEPtgQGa@cWiXQkJIt0JDSITCRQiEQkYImEJJQAAACLFon1D7bxibQkkAAAAIlU"
    . "JCyLlCTkAAAAixS6iZQktAAAAOs3jTRxD6@AifKBxgAEAAAPr@HB4AsPr86LdCQ8"
    . "AcG4@gUAACnQD6@GD6@GAcg5ww+DpAAAAIPFCItEJCQ7hCS0AAAAD4OjCgAAi0Qk"
    . "eINEJCQCi1UAi10EhcB0D4X@D4SbCwAAi5QksAAAAInRD7bGi3QkSA+20iuUJJQA"
    . "AADB6RAPtskrhCSQAAAAKfGB+@@@@z+JVCQ8D4Zk@@@@id7B7hCJ8g+28g+vyQ+v"
    . "9jnxd4QPts8Pr8APr8k5yA+Hc@@@@4tEJDwPttsPr9uJwg+v0DnaD4dc@@@@gXwk"
    . "LP@@@wB2EoX@D4TVCQAAgywkAQ+IywkAAIPHAYNEJDRYOXwkFA+Fjf7@@4tsJByL"
    . "fCQgi4QkAAEAAINEJAwBi3QkDIXAD4SwBwAAi1QkCAOUJNAAAACNjv@@@z+LRCQE"
    . "A4QkzAAAAMHiEAnQi5QkAAEAAIkEiouEJLgAAACFwA+Fdvn@@4tEJDArBCQ5tCQE"
    . "AQAAi1QkQIkEig+PaQcAAIuEJAwBAAAPr4QkCAEAAIP4AQ+F@Pf@@4tEJAyBxJgA"
    . "AABbXl9dwmQAi4QksAAAAIu0JNgAAADHBCQAAAAAx0QkBAAAAACDwAHB4AeJhCSw"
    . "AAAAi4Qk1AAAAMHgAoX2iUQkDInoi6wksAAAAA+O3vX@@4ucJNQAAACF235ki4wk"
    . "vAAAAItcJCiLvCS8AAAAA1wkBAHBA0QkDIlEJAgBx5APtlECD7ZBAQ+2MWvAS2vS"
    . "JgHCifDB4AQp8AHQOegZwIPBBIPDAffQg8ACiEP@Ofl1zouUJNQAAAABVCQEi0Qk"
    . "CIMEJAEDRCQ0izQkObQk2AAAAA+Fef@@@+nc+@@@iwQk6Yv3@@+LhCTwAAAAi7Qk"
    . "6AAAAA+vhCTsAAAA0aQktAAAAMdEJDABAAAAjQSGicaJRCQQi4Qk+AAAAMH4CoPA"
    . "AYO8JLQAAAACiUQkLHYRgX4I@@@@AA+WwA+2wIlEJDCLRCQQi0AEicIPtswPtsDB"
    . "6hAPttKJ1g+v8ol0JHyJzg+v8Ym0JIAAAACJxg+v8IuEJPAAAACFwIm0JIQAAAAP"
    . "jroIAACLdCQsi4QkDAEAADHtx0QkPAAAAADHRCQYAAAAAA+vxolEJFCLhCTsAAAA"
    . "D6@GweACiUQkYIuEJOgAAACDwAKJRCREifCNNLUAAAAAiXQkOInGD6+EJAgBAACJ"
    . "dCRIiUQkNIuEJOwAAACFwA+OhwEAAItEJETHRCQgAAAAAIlEJBSLRCQsiUQkHGaQ"
    . "i0QkFA+2MIl0JASJxg+2QP8Ptk7+vgIAAACIRCQkiUQkCA+2wYhMJCiJRCQMjXYA"
    . "ObQktAAAAA+GmwAAAItMJBCLfCQEiwSxg8YCi1yx@InCD7bMK0wkCMHqEA+2wCtE"
    . "JAwPttIp+oH7@@@@P4kMJHcujSx6D6@Jjb0ABAAAD6@6weELD6@XAcq5@gUAACnp"
    . "D6@ID6@BAdA5w3M3Me3rkInfwe8QifkPtvkPr9IPr@85+nfoixQkD7b@D6@@idEP"
    . "r8o5+XfWD7bbD6@AD6@bOdh3yb0BAAAAO2wkMHRji0QkPIt0JBiLvCTgAAAAmY0c"
    . "tQAAAAD3vCTwAAAAD6+EJMAAAACJwYtEJCCZ97wk7AAAAItUJATB4hCNBIGJBLcP"
    . "tkQkJIPGAYl0JBiLtCTkAAAAweAICdAPtlQkKAnQiQQei3QkHItEJCyLfCQ4i0wk"
    . "NAF8JBQBTCQgAfA5tCTsAAAAfgmJRCQc6ZP+@@+LdCRIi0QkLItUJFCLTCRgAVQk"
    . "PAFMJEQB8Dm0JPAAAAAPjq8DAACJRCRI6Tr+@@8rrCTAAAAAi0QkKAOEJNQAAACJ"
    . "RCQUjUX8iUQkCItEJDSD6AiJRCQgi4Qk1AAAAIPAAolEJByLhCTQAAAAg+gBicaJ"
    . "BCSLhCTQAAAAA4Qk2AAAADnGD48fAQAAi7QkzAAAAIPAAcdEJAwAAAAAiUQkJIuE"
    . "JNQAAACD7gGJdCQsi7QkzAAAAAHwi7Qk1AAAAIlEJDSNeAErhCTMAAAAjTS1CAAA"
    . "AIPAAol0JDyJRCRIi0QkLIt0JDQ58A+PogAAAInBiwQki3QkDCu0JMwAAACLXCQI"
    . "A3QkFAOcJLwAAAD30MHoH4lEJATrVI12AI28JwAAAAA5jCTEAAAAfkWAfCQEAHQ+"
    . "iwQkOYQkyAAAAH4yD7ZTAg+2QwGDwwQPtmv8a8BLa9ImAcKJ6MHgBCnoAdDB6AeI"
    . "RA4Bg8EBOc90FIXJebIxwIPDBIhEDgGDwQE5z3Xsi3QkPAF0JAiLdCRIAXQkDIME"
    . "JAGLVCQgiwQkAVQkCDlEJCQPhTX@@@+LjCTYAAAAhckPjvrw@@+LhCTYAAAAi2wk"
    . "FANsJBzHRCQIAQAAAMdEJAwAAAAAg8ABiUQkFIuEJNQAAACJbCQEg8AEiUQkIIuE"
    . "JLQAAACLlCTUAAAAhdIPjqEAAACLVCQEi1wkKIt0JCADXCQMidErjCTUAAAAAdaJ"
    . "DCQPtkIBD7YqvwIAAAADhCSwAAAAOehyRw+2agI56HI@iwwkD7Zp@jnocjQPtmn@"
    . "OehyLA+2KTnociUPtm7+OehyHQ+2bv856HIVD7Y+OfgZ@@fXg8cCifaNvCcAAAAA"
    . "ifmDBCQBg8IBiAuDxgGDwwGLPCQ5fCQEdYiLvCTUAAAAAXwkDINEJAgBi0wkHIt0"
    . "JAgBTCQEOXQkFA+FNf@@@4mEJLQAAADpbvb@@8dEJEQAAAAAx0QkMAAAAADHRCQ4"
    . "AAAAAMdEJBgAAAAA6UXv@@+LRCQEhcAPiN@2@@85+A+P1@b@@4tEJAiFwA+Iy@b@"
    . "@znoD4@D9v@@g0QkcAGJ6In9iceLdCQ4i0QkGDnGD03Gg7wkrAAAAAOJxolEJBSL"
    . "RCQID4@nAAAAD6+EJNQAAAADRCQEhfYPhEwDAAADhCTcAAAAi3QkMDHSi1wkRIk0"
    . "JInB6yk5VCQ4fhaLtCTkAAAAiwSWAcj2AAF1BYPrAXgqg8IBOVQkFA+EVfj@@zlU"
    . "JBh+0Yu0JOAAAACLBJYByIA4AXfAgywkAXm6g7wkuAAAAAkPhA32@@+DRCRUAemL"
    . "7@@@i0QkGMdEJEQAAAAAD6+EJPQAAADHRCQ4AAAAAMH4ColEJDDpz+7@@4N8JFgB"
    . "dB+DfCRYAg+EqAIAAINsJAQB6db1@@+DRCRMAekr7@@@g0QkBAHpwvX@@5CNdCYA"
    . "A4Qk0AAAAItUJAQPr4QkwAAAAAOUJMwAAACDvCSsAAAABY0EkA+E5vX@@4lEJCQD"
    . "hCSwAAAAi7QkvAAAAA+2dAYCiXQkKIu0JLwAAAAPtnQGAYl0JCyLtCS8AAAAD7YE"
    . "BolEJDSLRCQUhcAPhAgCAACLRCREiWwkHIn1iXwkIIlEJDyLRCQwiQQkMcCJx+t1"
    . "OXwkOH5ii4Qk5AAAAItUJCSLXCQoAxS4D7ZMFQIPtkQVAStEJCwPtlQVACtUJDSJ"
    . "zgHZKd6NmQAEAAAPr8APr97B4AsPr94Bw7j+BQAAKcgPr8IPr8IB2DmEJLQAAABy"
    . "B4NsJDwBeHyDxwE5fCQUD4S29v@@OXwkGH6Fi4Qk4AAAAItUJCSLXCQoAxS4D7ZM"
    . "FQIPtkQVAStEJCwPtlQVACtUJDSJzgHZKd6NmQAEAAAPr8APr97B4AsPr94Bw7j+"
    . "BQAAKcgPr8IPr8IB2DmEJLQAAAAPgyb@@@+DLCQBD4kc@@@@i2wkHIt8JCDpCv7@"
    . "@8dEJDAAAAAAx0QkGAAAAADpT@H@@zHS6ePz@@+NdgCBfCQs@@@@AA+H+@X@@+nk"
    . "9f@@i1QkFItEJDCF0okEJA+E@fX@@zHb6xONtgAAAACDwwE5XCQUD4SQAAAAi7Qk"
    . "4AAAAItEJCgDBJ6LtCTkAAAAiwyei7QkvAAAAA+2dAYCicrB6hAp1ouUJLwAAAAP"
    . "r@Y7dCR8D7ZUAgGIVCQci5QkvAAAAA+2BAJ@Kw+2VCQcD7b1KfIPr9I7lCSAAAAA"
    . "fxUPttEp0A+vwDuEJIQAAAAPjnn@@@+DLCQBD4lv@@@@iYwksAAAAOke@f@@iYwk"
    . "sAAAAOlK9f@@i0QkMIkEJOk+9f@@g0QkCAHpLvP@@8dEJDAAAAAAx0QkRAAAAADH"
    . "RCQYAAAAAOkO7P@@MdLpvPL@@w+2VCRQi0QkSMHgEMHiCAnQD7ZUJGAJ0ImEJLAA"
    . "AADp0vT@@5CQkJCQkJCQkA=="
    x64:="QVdBVkFVQVRVV1ZTSIHsqAAAAEhjhCSgAQAASIu0JJgBAACD+QWJjCTwAAAAiZQk"
    . "+AAAAEWJxESJjCQIAQAATIu0JGgBAACLrCRwAQAAi7wkeAEAAEiNBIZIiUQkUA+E"
    . "EQUAAIX@D44TEQAAMdsx9kyJtCRoAQAAiRwkiXQkFDHAi5wk8AAAAESLrCRAAQAA"
    . "RTHSTIu0JGABAACLtCSoAQAARTH@RImEJAABAABBicRMY1wkFEUxyUUxwEwDnCRo"
    . "AQAAhe1@Net6Dx+AAAAAAEEPr8WJwUSJyJn3@QHBQ4A8AzF0PEmDwAFJY8dBAfFB"
    . "g8cBRDnFQYkMhn5DRInQmff@g@sEdckPr4QkGAEAAInBRInImff9Q4A8AzGNDIF1"
    . "xEiLlCRYAQAASYPAAUljxEEB8UGDxAFEOcWJDIJ@vQFsJBSDBCQBRAOUJLABAACL"
    . "BCQ5xw+FVv@@@0SJ4ESJZCQUTIu0JGgBAAAPr4QkgAEAAESLpCQAAQAAwfgKiUQk"
    . "OIuEJIgBAABBD6@HwfgKiUQkQIO8JPAAAAAED4TIBAAATGOsJEABAACLtCQwAQAA"
    . "TInoSAOEJFABAABIiUQkKIuEJBgBAAAPr4QkOAEAAI0EsIu0JBgBAACJRCQgi4Qk"
    . "QAEAAPfYg7wk8AAAAAGNBIaJRCQwD4SvBAAAg7wk8AAAAAIPhJQJAACDvCTwAAAA"
    . "Aw+E8gwAAIuUJJABAACF0g+FHgcAAEiLRCQoSImEJFABAACLfCQUi3QkOLgAAAAA"
    . "OfcPT8dEO3wkQIlEJBR@A0Ux@0SLtCRAAQAARIuUJEgBAABEK7QkqAEAAEQrlCSw"
    . "AQAAg7wkCAEAAAkPhI8AAACLhCQIAQAAg+gBg@gHD4e8AgAAg@gDiUQkYA+OtwIA"
    . "AMdEJEgAAAAAxwQkAAAAAEQ7dCRIx0QkWAAAAAAPjN0AAABEO1QkWA+M+A8AAIt0"
    . "JEiLfCRgRInwKfBA9scCD0TGi3QkWInCRInQidUp8ED2xwEPRMaD@wMPT+gPT8JB"
    . "icXpyQ4AAGYPH4QAAAAAAESJ8EGNUgHHRCR8AAAAAMHoH8dEJHgBAAAAx0QkXAAA"
    . "AABEAfDHRCRwAAAAAMcEJAAAAADR+EGJxUSJ0MHoH0QB0NH4icVBjUYBiccPr@o5"
    . "0A9MwoPACIm8JJQAAACJxw+v+Im8JJgAAACLvCSUAAAAOXwkfH0Zi7wkmAAAADl8"
    . "JHDHRCR0AAAAAA+MdgUAAEiDvCSYAQAAAA+E5gcAAIuEJLABAAAPr4QkqAEAAIP4"
    . "AQ+EzgcAAIuMJAgBAACFyQ+FRQEAAIsEJIP4AQ+OOQEAAIPoAkyLRCRQTIucJJgB"
    . "AABIjRyFBAAAAEUxyUUx0kOLdAgEQ4sUCESJ0UOLfAsETInQOdZyFOlJCAAADx8A"
    . "SIPoAUGLFIA51nMdQYlUgARBixSDg+kBg@n@QYlUgwR13kjHwP@@@@9Jg8EESIPA"
    . "AUmDwgFJOdlBiTSAQYk8g3WeRIuMJKgBAABEi5wksAEAAEUPr8lFD6@bQcH5AkHB"
    . "+wJEiyQkTIuUJJgBAAAx9jHAQYsssonvD7fdwe8QhcB0KkUxwEOLDIIPt9Ep2g+v"
    . "0kQ5yn0NwekQKfkPr8lBOct@E0mDwAFEOcB@2Uhj0IPAAUGJLJJIg8YBQTn0f7NI"
    . "gcSoAAAAW15fXUFcQV1BXkFfw4sEJDmEJKABAAAPj20NAACLhCSwAQAAD6+EJKgB"
    . "AACD+AEPhHoGAABEi4wkqAEAAESLnCSwAQAAMcCLFCRFD6@JRQ+v20HB+QJBwfsC"
    . "hdIPjzr@@@@rlWYPH0QAAMdEJGAAAAAARInQx0QkSAAAAABFifLHBCQAAAAAQYnG"
    . "6Tv9@@8xwIO8JPgAAAACD5TAiYQkgAAAAA+E3wYAADHAg7wk+AAAAAEPlMBFhcCJ"
    . "hCSEAAAAD4TkDgAATYnxTIm0JGgBAACLnCQYAQAASIu0JFgBAABMi6wkYAEAAEUx"
    . "wESLtCSoAQAARIu8JLABAABFMdJFixlJg8FYRInYwegQQQ+vx5n3@w+vw4nBQQ+3"
    . "w0EPr8aZ9@2NBIFCiQSGQYtBrEGNBEJBg8IWQ4lEhQBJg8ABRTnEd7uLhCSAAQAA"
    . "TIu0JGgBAABEiZwk+AAAAESJZCQUQQ+vxMH4ColEJDhJjUYIx0QkQAAAAABFMf9I"
    . "iUQkCOnK+@@@i4Qk+AAAAMHoEA+vhCSwAQAAmff@D6+EJBgBAACJwQ+3hCT4AAAA"
    . "D6+EJKgBAACZ9@2NBIGJhCT4AAAA6Yn7@@+J+EUB5ESLnCRIAQAAD6@FSJhMAfCB"
    . "OP@@@wBIiUQkCA+WwEWF2w+2wIlEJBgPjjr7@@+LvCRAAQAAx0QkJAAAAAAxwMdE"
    . "JDwAAAAAQb7+BQAARIl8JGTB5wKJfCRMRIuUJEABAABFhdIPjhwBAABIY1QkIEiL"
    . "vCQQAQAARTH@TI1sFwJIY1QkPEgDVCQoSIkUJA8fQABBD7Z1AEyLTCQIRTHbQQ+2"
    . "bf9BD7Z9@us@Dx+AAAAAAESNBHAPr8lFjZAABAAARA+v0MHhC0EPr8IBwUSJ8EQp"
    . "wEGJwEQPr8JBD6@QAco503NjSYPBCDHARTnjc11BixFBi1kEQYPDAonQD7bOD7bS"
    . "wegQKekp+g+2wCnwgfv@@@8@dpxBidhBwegQRQ+2wA+vwEUPr8BEOcB3tw+2xw+v"
    . "yQ+vwDnBd6oPttsPr9IPr9s52neduAEAAAA7RCQYSIs8JA+UwkmDxQSDwgFCiBQ@"
    . "SYPHAUQ5vCRAAQAAD48e@@@@i3QkTAF0JCCLtCRAAQAAAXQkPINEJCQBi1wkMIt8"
    . "JCQBXCQgObwkSAEAAA+Ftf7@@0SLfCRki4QkkAEAAIXAD4S@+f@@g4QkMAEAAAGL"
    . "hCRAAQAASIt8JChFMduLrCRIAQAATIusJFABAAAx20SNUP+JxoX2fk1IY9MxyQ+2"
    . "BBdNjUwVAEyNRBcBMdLrGYXJQQ+2AA+E8wwAAEEPtlD@SYPBAUmDwAEJ0EQ50Q+E"
    . "0QsAAEEPthCDwQEJ0DnOQYgBdcwB80GDwwFEOd1@puk@+f@@RInwRYnWQYnCi0Qk"
    . "XIXAD4WiCQAAg+0Bg0QkdAGDRCRwAYt0JHg5dCR0D4x7CAAAi3wkXIn4g+ABAcaJ"
    . "+IPAAYl0JHiD4AOJRCRc6Tb6@@+LhCRIAQAAg4QkMAEAAAGFwA+PFP@@@+nT+P@@"
    . "jQSQiUQkJIuEJIAAAACFwA+FTQsAAEiLRCQIRTHbi3wkOEiJRCQwi0QkGIXAD4R4"
    . "AQAARIlUJCBIi7QkWAEAAItEJCRIi4wkEAEAAEiLnCQQAQAARWvTFkIDBJ5Ii7Qk"
    . "EAEAAI1QAkhj0g+2NBaNUAFImA+2BAFIi0wkMEhj0g+2HBOLEUmJyYhEJEyJhCSc"
    . "AAAAiVQkKEiLlCRgAQAAiFwkPIlcJGhGiySa6z1EjQRxD6@ARIlEJGRBgcAABAAA"
    . "RA+vwcHgC0EPr8gByLn+BQAAK0wkZA+vyg+v0QHQOcMPg48AAABJg8EIRTniD4Nd"
    . "CgAAi4QkhAAAAEGDwgJBixFBi1kEhcB0EE2F2w+ERAsAAIuUJPgAAACJ0Q+2xg+2"
    . "0sHpECtEJGgrlCScAAAAD7bJKfGB+@@@@z8Phm3@@@9BidhBwegQRQ+2wA+vyUUP"
    . "r8BEOcF3jw+2zw+vwA+vyTnId4IPttsPr9IPr9s52g+Hcf@@@4F8JCj@@@8AdhJN"
    . "hdsPhJwJAACD7wEPiJMJAABJg8MBSINEJDBYRDlcJBgPj5L+@@9Ei1QkIIMEJAFI"
    . "g7wkmAEAAACLNCQPhE8HAABIY8aLlCQ4AQAARIuEJAgBAABIjQyFAAAAAIuEJDAB"
    . "AABIi5wkmAEAAAHqweIQRAHoCdBFhcCJRAv8D4WS+f@@i0QkOCn4ObQkoAEAAEiL"
    . "fCRQiUQP@A+PAQcAAIuEJLABAAAPr4QkqAEAAIP4AQ+FQfj@@4sEJOlC+f@@i4Qk"
    . "+AAAAESLjCRIAQAARTHbMduDwAHB4AdFhcmJhCT4AAAAi4QkQAEAAI00hQAAAAAP"
    . "jkL2@@9Ei2wkIIusJPgAAABMi7QkEAEAAIu8JEABAACF@35aTGPTTANUJChJY8VJ"
    . "jUwGAkUxwGYPH4QAAAAAAA+2EQ+2Qf9ED7ZJ@mvAS2vSJgHCRInIweAERCnIAdA5"
    . "6BnASIPBBPfQg8ACQ4gEAkmDwAFEOcd@x0EB9QH7QYPDAUQDbCQwRDmcJEgBAAB1"
    . "j+ny+@@@TInQ6dv3@@+J+EUB5MdEJCQBAAAAD6@FweACSJhMAfBIicZIiUQkCIuE"
    . "JIgBAADB+AqDwAFBg@wCiUQkIHYRgX4I@@@@AA+WwA+2wIlEJCRIi0QkCItABInC"
    . "D7bMD7bAweoQD7bSidYPr@KJtCSIAAAAic4Pr@GJtCSMAAAAicYPr@CF@4m0JJAA"
    . "AAAPjpoIAACLdCQgi4QksAEAADHJTIl0JEDHRCQ8AAAAAMdEJBQAAAAAiawkcAEA"
    . "AA+vxol0JEyJvCR4AQAAiUQkZInwD6@FweACSJhIiUQkaInwweACSJhIiUQkKIuE"
    . "JKgBAAAPr8aJRCQ4SItEJAhIg8AISIlEJDCLnCRwAQAAhdsPjl4BAACLRCQgTIts"
    . "JEDHBCQAAAAAicUPH0QAAEUPtn0BRQ+2dQBBuwIAAABBD7Z1AkyLTCQwRIn@RIh0"
    . "JBjrOkSNBHAPr8lFjZAABAAARA+v0MHhC0EPr8IBwbj+BQAARCnAQYnARA+vwkEP"
    . "r9AByjnTc2VJg8EIMclFOdx2X0GLEUGLWQRBg8MCidAPts4PttLB6BBEKflEKfIP"
    . "tsAp8IH7@@@@P3aYQYnYQcHoEEUPtsAPr8BFD6@ARDnAd7UPtscPr8kPr8A5wXeo"
    . "D7bbD6@SD6@bOdp3m7kBAAAAO0wkJHRdi0QkPItcJBTB5wjB5hAJ@g+2fCQYmUxj"
    . "y@e8JHgBAAAJ@g+vhCQYAQAAQYnAiwQkmfe8JHABAABIi5QkWAEAAEGNBIBCiQSK"
    . "idiDwAGJRCQUSIuEJGABAABCiTSIi0QkIEwDbCQoi3QkOAE0JAHoOawkcAEAAH4H"
    . "icXpuf7@@4t8JEyLRCQgi1wkZAFcJDxIi1wkaEgBXCRAAfg5vCR4AQAAD46IAwAA"
    . "iUQkTOlh@v@@SItEJChMAehIiQQki0QkICuEJBgBAACNePyLRCQwg+gIiUQkGIuE"
    . "JEABAACDwAKJRCRMi4QkOAEAAI1w@wOEJEgBAAA5xg+P@AAAAIPAAYucJDABAABE"
    . "iXwkZIlEJCCLhCRAAQAARTH2RIucJCABAABEi7wkKAEAAI1r@0yJbCRoAdiLnCRA"
    . "AQAAiUQkJESNUAErhCQwAQAAjRydCAAAAIPAAolcJDCJRCQ8O2wkJH98SIucJBAB"
    . "AABIY8dNY8aJ6UwDBCRMjUwDAonz99PB6x@rSQ8fQABBOct+RITbdEBBOfd+O0EP"
    . "thFBD7ZB@0UPtmn+a8BLa9ImAcJEiejB4AREKegB0MHoB4PBAUGIAEmDwQRJg8AB"
    . "RDnRdAiFyXm3McDr5QN8JDBEA3QkPIPGAQN8JBg5dCQgD4Vt@@@@RIt8JGRMi2wk"
    . "aESLhCRIAQAARYXAD4618f@@SGNsJExIiwQkTY11A0SJfCQgRIu8JPgAAAC+AQAA"
    . "ADH@SffVSI1cKAGLhCRIAQAAg8ABiQQki4QkQAEAAIPoAUiDwAFIiUQkGIuMJEAB"
    . "AACFyQ+OrAAAAEiLRCQYSGPXSANUJChNjQQeSY1MHQBMjRwYSInYZg8fhAAAAAAA"
    . "RA+2IEQPtlD@QbkCAAAARQH8RTnUckxED7ZQAUU51HJCRA+2Uf5FOdRyOEQPtlH@"
    . "RTnUci5ED7YRRTnUciVFD7ZQ@kU51HIbRQ+2UP9FOdRyEUUPtghFOcxFGclB99FB"
    . "g8ECSIPAAUSICkmDwAFIg8IBSIPBAUw52A+Fgf@@@wO8JEABAACDxgFIAes5NCQP"
    . "hTb@@@9Ei3wkIOnZ9v@@x0QkQAAAAADHRCQ4AAAAAEUx@8dEJBQAAAAA6fTv@@9F"
    . "he0PiFX3@@9FOfUPj0z3@@+F7Q+IRPf@@0Q51Q+PO@f@@4NEJHwBRInQRYnyQYnG"
    . "i0QkFEE5x0EPTceDvCTwAAAAA4nHiUQkGInoD4@vAAAAD6+EJEABAACF@0aNBCgP"
    . "hHwDAABEi0wkQIt8JDgxyUiLhCRQAQAA6zNmDx9EAABBOdd+GkiLtCRgAQAARInC"
    . "AxSO9gQQAXUGQYPpAXgxSIPBATlMJBgPjr74@@87TCQUicp9y0iLtCRYAQAARYnD"
    . "RAMcjkKAPBgBd7WD7wF5sIO8JAgBAAAJD4R29v@@g0QkWAHpO@D@@4tEJBTHRCRA"
    . "AAAAAEUx@w+vhCSAAQAAwfgKiUQkOOmI7@@@g3wkXAF0HoN8JFwCD4TNAgAAQYPt"
    . "AelG9v@@g0QkSAHp4O@@@0GDxQHpM@b@@w8fgAAAAACLlCQwAQAAA4QkOAEAAA+v"
    . "hCQYAQAARAHqg7wk8AAAAAUPhFn2@@+NNJCLhCT4AAAASIu8JBABAABEi0wkGAHw"
    . "jVACRYXJSGPSD7YcF41QAUiYSGPSD7Y8F4l8JCRIi7wkEAEAAA+2BAeJRCQoD4Qu"
    . "AgAAi0QkQESJVCQgRTHbi3wkOEyLlCQQAQAAiUQkMOmMAAAARDt8JDx+dkiLhCRg"
    . "AQAAQosUmAHyjUICSJhBD7YMAo1CAUhj0kEPthQSSJgrVCQoQQ+2BAJBickB2StE"
    . "JCREjYEABAAAQSnZRQ+vwQ+vwEUPr8FBuf4FAADB4AtBKclEickPr8pEAcAPr9EB"
    . "0EE5xHILg2wkMAEPiJMAAABJg8MBRDlcJBgPjgb3@@9EO1wkFESJXCQ8D41k@@@@"
    . "SIuEJFgBAABCixSYAfKNQgJImEEPtgwCjUIBSGPSQQ+2FBJImCtUJChBD7YEAkGJ"
    . "yQHZK0QkJESNgQAEAABBKdlFD6@BD6@ARQ+vwcHgC0EBwLj+BQAAKcgPr8IPr8JE"
    . "AcBBOcQPg@n+@@+D7wEPifD+@@9Ei1QkIOni@f@@ZpDHRCQ4AAAAAMdEJBQAAAAA"
    . "6avx@@8x0uks9P@@Dx9AAIF8JCj@@@8AD4cz9v@@6Rz2@@+LRCQYi3wkOIXAD4Q4"
    . "9v@@RTHATIuMJBABAADrD0mDwAFEOUQkGA+OhgAAAEiLtCRYAQAAi0QkJEIDBIZI"
    . "i7QkYAEAAEKLDIaNUAJIY9JFD7YcEYnKweoQQSnTjVABSJhFD6@bRDmcJIgAAABB"
    . "D7YEAUhj0kEPthQRfCIPtt0p2g+v0jmUJIwAAAB8EQ+20SnQD6@AO4QkkAAAAH6A"
    . "g+8BD4l3@@@@iYwk+AAAAOn7@P@@iYwk+AAAAOmK9f@@i3wkOOmB9f@@g8UB6Xrz"
    . "@@@HRCQ4AAAAAMdEJEAAAAAAx0QkFAAAAADpoez@@zHS6Qvz@@8PtkQkPA+2VCRM"
    . "weYQweAICfAJ0ImEJPgAAADpG@X@@5CQkJCQkJCQkJA="
    MyFunc:=this.MCode(StrReplace((A_PtrSize=8?x64:x32),"@","/"))
  }
  text:=j[1], w:=j[2], h:=j[3]
  , err1:=this.Floor(j[4] ? j[5] : ini.err1)
  , err0:=this.Floor(j[4] ? j[6] : ini.err0)
  , mode:=j[7], color:=j[8], n:=j[9]
  ok:=(!ini.bits.Scan0 || mode<1 || mode>5) ? 0
    : DllCall(MyFunc.Ptr, "int",mode, "uint",color, "uint",n, "int",dir
    , "Ptr",ini.bits.Scan0, "int",ini.bits.Stride
    , "int",ini.bits.zw, "int",ini.bits.zh
    , "int",sx, "int",sy, "int",sw, "int",sh
    , "Ptr",ini.ss, "Ptr",ini.s1, "Ptr",ini.s0
    , "Ptr",text, "int",w, "int",h
    , "int",Floor(Abs(err1)*1024), "int",Floor(Abs(err0)*1024)
    , "int",(err1<0||err0<0), "Ptr",ini.allpos, "int",ini.allpos_max
    , "int",Floor(w*ini.zoomW), "int",Floor(h*ini.zoomH))
  return ok
}

PicInfo(text)
{
  if !InStr(text, "$")
    return
  static info:=Map(), bmp:=[]
  key:=(r:=StrLen(v:=Trim(text,"|")))<10000 ? v
    : DllCall("ntdll\RtlComputeCrc32", "uint",0
    , "Ptr",StrPtr(v), "uint",r*2, "uint")
  if info.Has(key)
    return info[key]
  comment:="", seterr:=err1:=err0:=0
  if RegExMatch(v, "<([^>\n]*)>", &r)
    v:=StrReplace(v,r[0]), comment:=Trim(r[1])
  if RegExMatch(v, "\[([^\]\n]*)]", &r)
  {
    v:=StrReplace(v,r[0]), r:=StrSplit(r[1] ",", ",")
    , seterr:=1, err1:=r[1], err0:=r[2]
  }
  color:=SubStr(v,1,InStr(v,"$")-1), v:=Trim(SubStr(v,InStr(v,"$")+1))
  mode:=InStr(color,"##") ? 5 : InStr(color,"#") ? 4
    : InStr(color,"**") ? 3 : InStr(color,"*") ? 2 : 1
  color:=RegExReplace(StrReplace(color,"@","-"), "[*#\s]")
  (mode=1 || mode=5) && color:=StrReplace(color,"0x")
  if (mode=5)
  {
    color:=Trim(StrSplit(color "/", "/")[1], "-")
    arr:=StrSplit(Trim(RegExReplace(v, "i)\s|0x"), ","), ",")
    n:=arr.Length, bmp.Push(buf:=Buffer(n*22*4)), v:=buf.Ptr
    shape:=(n>1 && StrLen(StrSplit(arr[1] "//","/")[3])=1 ? 1:0)
    For k1,v1 in arr
    {
      r:=StrSplit(v1 "/","/"), x:=this.Floor(r[1]), y:=this.Floor(r[2])
      , (A_Index=1) ? (x1:=x2:=x, y1:=y2:=y)
      : (x1:=Min(x1,x), x2:=Max(x2,x), y1:=Min(y1,y), y2:=Max(y2,y))
    }
    For k1,v1 in arr
    {
      r:=StrSplit(v1 "/","/"), x:=this.Floor(r[1])-x1, y:=this.Floor(r[2])-y1
      , NumPut("uint", y<<16|x, p:=v+(A_Index-1)*22*4)
      , NumPut("uint", n1:=Min(Max(r.Length-3,0),(shape?1:10)), p+=4)
      Loop n1
        c:=StrSplit(Trim(v1:=r[2+A_Index],"-") "-" color, "-")
        , x:=this.Floor(c[2]), x:=(x<=0||x>1?0:Floor(4606*255*255*(1-x)*(1-x)))
        , NumPut("uint", this.ToRGB(c[1],InStr(v1,"-")=1||(shape&&!v1)), p+=4)
        , NumPut("uint", (InStr(c[2],".")?x:this.Floor("0x" c[2])|0x40000000), p+=4)
    }
    color:=shape, w:=x2-x1+1, h:=y2-y1+1
  }
  else
  {
    r:=StrSplit(v ".", "."), w:=this.Floor(r[1])
    , v:=this.base64tobit(r[2]), h:=StrLen(v)//w
    if (w<1 || h<1 || StrLen(v)!=w*h)
      return
    arr:=StrSplit(color "/", "/"), arr.Pop(), n:=arr.Length
    , bmp.Push(buf:=Buffer(StrPut(v, "CP0") + n*2*4))
    , StrPut(v, buf.Ptr, "CP0"), v:=buf.Ptr, p:=v+w*h-4
    , color:=this.Floor(color)
    if (mode=1)
    {
      For k1,v1 in arr
        c:=StrSplit(Trim(v1,"-") "-", "-")
        , x:=this.Floor(c[2]), x:=(x<=0||x>1?0:Floor(4606*255*255*(1-x)*(1-x)))
        , NumPut("uint", this.ToRGB(c[1],InStr(v1,"-")=1), p+=4)
        , NumPut("uint", (InStr(c[2],".")?x:this.Floor("0x" c[2])|0x40000000), p+=4)
    }
  }
  return info[key]:=[v, w, h, seterr, err1, err0, mode, color, n, comment]
}

ToRGB(color, f:=0)
{
  static tab:=""
  if (!tab)
    tab:=Map(), tab.CaseSense:="Off"
    , tab.Set("Black", "000000", "White", "FFFFFF"
    , "Red", "FF0000", "Green", "008000", "Blue", "0000FF"
    , "Yellow", "FFFF00", "Silver", "C0C0C0", "Gray", "808080")
  return this.Floor("0x" (tab.Has(color)?tab[color]:color))&0xFFFFFF|(f?0x1000000:0)
}

GetBitsFromScreen(&x:=0, &y:=0, &w:=0, &h:=0
  , ScreenShot:=1, &zx:=0, &zy:=0, &zw:=0, &zh:=0)
{
  static CAPTUREBLT:=""
  if (CAPTUREBLT="")
  {
    DllCall("Dwmapi\DwmIsCompositionEnabled", "Int*", &i:=0)
    CAPTUREBLT:=i ? 0 : 0x40000000
  }
  if InStr(A_OSVersion, ".")
    Try DllCall("SetThreadDpiAwarenessContext", "Ptr",-3)
  (!IsObject(this.bits) && this.bits:={Scan0:0, hBM:0, oldzw:0, oldzh:0})
  , bits:=this.bits
  if (!ScreenShot && bits.Scan0)
  {
    zx:=bits.zx, zy:=bits.zy, zw:=bits.zw, zh:=bits.zh
    , w:=Min(x+w,zx+zw), x:=Max(x,zx), w-=x
    , h:=Min(y+h,zy+zh), y:=Max(y,zy), h-=y
    return bits
  }
  cri:=A_IsCritical
  Critical
  zx:=SysGet(76), zy:=SysGet(77), zw:=SysGet(78), zh:=SysGet(79)
  this.UpdateBits(bits, zx, zy, zw, zh)
  , w:=Min(x+w,zx+zw), x:=Max(x,zx), w-=x
  , h:=Min(y+h,zy+zh), y:=Max(y,zy), h-=y
  if (!ScreenShot || w<1 || h<1 || !bits.hBM)
  {
    Critical cri
    return bits
  }
  sx:=x, sy:=y, sw:=w, sh:=h, x--, y--, w+=2, h+=2
  , w:=Min(x+w,zx+zw), x:=Max(x,zx), w-=x
  , h:=Min(y+h,zy+zh), y:=Max(y,zy), h-=y
  mDC:=DllCall("CreateCompatibleDC", "Ptr",0, "Ptr")
  oBM:=DllCall("SelectObject", "Ptr",mDC, "Ptr",bits.hBM, "Ptr")
  hDC:=DllCall("GetWindowDC","Ptr",DllCall("GetDesktopWindow","Ptr"),"Ptr")
  DllCall("BitBlt","Ptr",mDC,"int",x-zx,"int",y-zy,"int",w,"int",h
    , "Ptr",hDC, "int",x, "int",y, "uint",0xCC0020|CAPTUREBLT)
  DllCall("ReleaseDC", "Ptr",DllCall("GetDesktopWindow","Ptr"), "Ptr",hDC)
  DllCall("SelectObject", "Ptr",mDC, "Ptr",oBM)
  DllCall("DeleteDC", "Ptr",mDC)
  x:=sx, y:=sy, w:=sw, h:=sh
  Critical cri
  return bits
}

UpdateBits(bits, zx, zy, zw, zh)
{
  if (zw>bits.oldzw || zh>bits.oldzh || !bits.hBM)
  {
    Try DllCall("DeleteObject", "Ptr",bits.hBM)
    bits.hBM:=this.CreateDIBSection(zw, zh, bpp:=32, &ppvBits)
    , bits.Scan0:=(!bits.hBM ? 0:ppvBits)
    , bits.Stride:=((zw*bpp+31)//32)*4
    , bits.oldzw:=zw, bits.oldzh:=zh
  }
  bits.zx:=zx, bits.zy:=zy, bits.zw:=zw, bits.zh:=zh
}

CreateDIBSection(w, h, bpp:=32, &ppvBits:=0)
{
  NumPut("int",40, "int",w, "int",-h, "short",1, "short",bpp, bi:=Buffer(40,0))
  return DllCall("CreateDIBSection", "Ptr",0, "Ptr",bi
    , "int",0, "Ptr*",&ppvBits:=0, "Ptr",0, "int",0, "Ptr")
}

MCode(hex)
{
  flag:=((hex~="[^A-Fa-f\d\s]") ? 1:4), len:=0
  Loop 2
    if !DllCall("crypt32\CryptStringToBinary", "Str",hex, "uint",0, "uint",flag
    , "Ptr",(A_Index=1?0:(p:=Buffer(len)).Ptr), "uint*",&len, "Ptr",0, "Ptr",0)
      return
  if DllCall("VirtualProtect", "Ptr",p.Ptr, "Ptr",len, "uint",0x40, "uint*",0)
    return p
}

base64tobit(s)
{
  ListLines (lls:=A_ListLines)?0:0
  Chars:="0123456789+/ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
  Loop Parse, Chars
    if InStr(s, A_LoopField, 1)
      s:=RegExReplace(s, "[" A_LoopField "]", ((i:=A_Index-1)>>5&1)
      . (i>>4&1) . (i>>3&1) . (i>>2&1) . (i>>1&1) . (i&1))
  s:=RegExReplace(RegExReplace(s,"[^01]+"),"10*$")
  ListLines lls
  return s
}

bit2base64(s)
{
  ListLines (lls:=A_ListLines)?0:0
  s:=RegExReplace(s,"[^01]+")
  s.=SubStr("100000",1,6-Mod(StrLen(s),6))
  s:=RegExReplace(s,".{6}","|$0")
  Chars:="0123456789+/ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
  Loop Parse, Chars
    s:=StrReplace(s, "|" . ((i:=A_Index-1)>>5&1)
    . (i>>4&1) . (i>>3&1) . (i>>2&1) . (i>>1&1) . (i&1), A_LoopField)
  ListLines lls
  return s
}

ASCII(s)
{
  if RegExMatch(s, "\$(\d+)\.([\w+/]+)", &r)
  {
    s:=RegExReplace(this.base64tobit(r[2]),".{" r[1] "}","$0`n")
    s:=StrReplace(StrReplace(s,"0","_"),"1","0")
  }
  else s:=""
  return s
}

}  ;// Class End
