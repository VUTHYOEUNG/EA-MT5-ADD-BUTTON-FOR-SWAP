#property strict
#property version "2.31"
#property description "Manual trend-line system with an independent optional SAR channel engine."

#include <Trade/Trade.mqh>

enum ENUM_TREND_ENTRY
  {
   ENTRY_MARKET = 0,
   ENTRY_LIMIT = 1
  };

input bool               EnableTrading       = true;
input ENUM_TREND_ENTRY   EntryType           = ENTRY_MARKET;
input double             FixedLots           = 0.05;
input double             EntryPercent        = 50.0;
input int                MaxPositions        = 500;

input int                LimitDistancePoints = 100;
input int                XStepPoints         = 100;

input bool               AutoFollowX         = true;
input int                StopLossPoints      = 90000;
input int                TakeProfitPoints    = 2000;

input ENUM_TIMEFRAMES    EmaTimeframe        = PERIOD_H4;
input int                EmaFastPeriod       = 100;
input int                EmaSlowPeriod       = 400;
input int                EmaCandleIndex      = 2;
input ulong              MagicNumber         = 26001230;
input int                DeviationPoints     = 20;

input group "Channel Automated System - SAR"
input bool               ChannelTradingEnabled       = false;
input ulong              ChannelMagicNumber          = 26001231;
input ENUM_TIMEFRAMES    ChannelSignalTimeframe      = PERIOD_M15;
input double             ChannelSarStep              = 0.02;
input double             ChannelSarMaximum           = 0.2;
input bool               ChannelUseLimitOrders       = false;
input int                ChannelEntryDistancePoints  = 100;
input bool               ChannelUseStopLoss          = true;
input int                ChannelStopLossPoints       = 900;
input bool               ChannelUseTakeProfit        = true;
input int                ChannelTakeProfitPoints     = 1800;
input double             ChannelFixedLot             = 0.01;
input bool               ChannelUseOptimizedLot      = false;
input double             ChannelOptimizedLotPercent  = 1.0;
input double             ChannelMaxLot               = 100.0;
input int                ChannelMaxBuyPositions      = 1;
input int                ChannelMaxSellPositions     = 1;
input bool               ChannelUseSpreadProtection  = true;
input int                ChannelMaxSpreadPoints      = 200;
input bool               ChannelUseSlippage          = true;
input int                ChannelSlippagePoints       = 20;
input bool               ChannelUseTrailingStop      = false;
input int                ChannelTrailActivationPoints= 200;
input int                ChannelTrailDistancePoints  = 100;
input int                ChannelTrailStepPoints      = 20;

// Layout rows: X,Y,width,height|caption. X is relative to the SAR row's left edge.
input group "SAR monitor layout"
input string LayoutSarM1="0,8,250,40|";       input color ColorSarM1=clrGray;
input string LayoutSarM5="254,8,250,40|";     input color ColorSarM5=clrGray;
input string LayoutSarM15="508,8,250,40|";    input color ColorSarM15=clrGray;
input string LayoutSarM30="762,8,250,40|";    input color ColorSarM30=clrGray;
input string LayoutSarH1="1016,8,250,40|";    input color ColorSarH1=clrGray;
input string LayoutSarH4="1270,8,250,40|";    input color ColorSarH4=clrGray;
input string LayoutSarD1="1524,8,250,40|";    input color ColorSarD1=clrGray;
input group "Session monitor layout"
input string LayoutSydney="0,50,250,40|";     input color ColorSydney=clrBlue;
input string LayoutTokyo="254,50,250,40|";    input color ColorTokyo=clrRed;
input string LayoutLondon="1270,50,250,40|";   input color ColorLondon=clrGreen;
input string LayoutNewYork="1524,50,250,40|";  input color ColorNewYork=clrRed;
input group "Clock and power monitor layout"
input string LayoutClock="533,52,400,35|";    input color ColorClock=clrGreen;
input string LayoutSwap="937,52,260,35|";     input color ColorSwap=clrBlue;
input string LayoutBuyers="0,92,500,40|";     input color ColorBuyers=clrBlue;
input string LayoutSellers="1270,92,500,40|"; input color ColorSellers=clrRed;
input group "Trading and setup button layout"
input string LayoutManualBuy="533,92,200,40|BUY";                    input color ColorManualBuy=clrBlue;
input string LayoutManualSell="1041,92,200,40|SELL";                  input color ColorManualSell=clrRed;
input string LayoutCloseProfit="533,134,200,40|CLOSE PROFITS ONLY";   input color ColorCloseProfit=clrGreen;
input string LayoutCloseAll="1041,134,200,40|CLOSE ALL (EMERGENCY)"; input color ColorCloseAll=clrGray;
input string LayoutXUp="533,176,200,40|X - UP";                      input color ColorXUp=clrBlue;
input string LayoutXDown="1041,176,200,40|X - DOWN";                 input color ColorXDown=clrRed;
input string LayoutFloating="533,218,200,40|"; input color ColorFloating=clrGreen;
input string LayoutMaxPips="1041,218,200,40|"; input color ColorMaxPips=clrBlue;
input string LayoutB="737,92,300,40|B - UPPER"; input color ColorB=clrBlue;
input string LayoutD="737,134,300,40|D - LOWER"; input color ColorD=clrRed;
input string LayoutX="737,176,300,40|X - REFERENCE"; input color ColorX=clrGreen;
input string LayoutTarget="737,218,300,40|"; input color ColorTarget=clrDarkSlateGray;
input string LayoutSignal="737,260,300,40|"; input color ColorSignal=clrBlue;
input string LayoutAction="737,302,300,40|"; input color ColorAction=clrDarkSlateGray;
input string LayoutConfirm="737,344,300,40|CONFIRM POINT"; input color ColorConfirm=clrGreen;
input string LayoutCancel="737,386,300,40|CANCEL"; input color ColorCancel=clrDimGray;
input string LayoutReset="737,344,300,40|CANCEL ALL SETTINGS / RESTART"; input color ColorReset=clrGreen;
input string LayoutEquity="737,386,300,40|"; input color ColorEquity=clrGreen;
input group "Flashing status colors"
input color SarUpColor=clrLime;
input color SarDownColor=clrRed;
input color SessionOpenColor=clrLime;
input color FlashOffColor=clrBlue;//  SAR 
//xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx

struct ButtonLayout
  {
   string id;
   int x,y,w,h;
   string caption;
   color background;
  };
ButtonLayout layouts[33];

CTrade trade;
CTrade channelTrade;
int fastHandle = INVALID_HANDLE;
int slowHandle = INVALID_HANDLE;
int channelSarHandle = INVALID_HANDLE;
datetime channelLastEntryBar = 0;
ENUM_TIMEFRAMES sarTimeframes[7]={PERIOD_M1,PERIOD_M5,PERIOD_M15,PERIOD_M30,
                                 PERIOD_H1,PERIOD_H4,PERIOD_D1};
string sarNames[7]={"M1","M5","M15","M30","H1","H4","D1"};
int sarHandles[7]={INVALID_HANDLE,INVALID_HANDLE,INVALID_HANDLE,INVALID_HANDLE,
                   INVALID_HANDLE,INVALID_HANDLE,INVALID_HANDLE};
int sarDirections[7]={0,0,0,0,0,0,0};
string prefix;
string statePrefix;
datetime pointTime[4];
double pointPrice[4];
datetime selectedXTime=0;
double selectedXPrice=0;
int xOffsetPoints=0; // X - UP / X - DOWN distance from the candle open
int pickLine = -1;
int pickCount = 0;
bool markerDragged = false;
long scanCursor = 0;
double highestBid = 0;
double lowestAsk = 0;
bool haveTicks = false;
datetime lastAttempt = 0;
string statusText = "Select two points for B and two points for D.";
string monitorText = "TARGET: waiting for X";
string signalText = "WAITING";
string actionText = "EA: WAITING";
color signalColor = clrGray;
color actionColor = clrDarkSlateGray;
bool flashOn = true;
bool autoPaused = false;
string resultText = " ";
ulong lastManualTick = 0;

string Name(const string suffix) { return prefix + suffix; }
string StateName(const string suffix) { return statePrefix + suffix; }

bool ReadLayout(const int index,const string id,const string row,const color background)
  {
   string coords[];
   int split=StringFind(row,"|");
   if(split<0 || StringSplit(StringSubstr(row,0,split),',',coords)!=4)
     {
      Print("TrendMap: invalid layout for ",id,"; use X,Y,W,H|caption.");
      return false;
     }
   for(int i=0;i<4;i++)
     {
      int n=StringLen(coords[i]);
      if(n==0 || n>6)
        {
         Print("TrendMap: invalid layout number for ",id);
         return false;
        }
      for(int j=0;j<n;j++)
        {
         ushort c=StringGetCharacter(coords[i],j);
         if(c<'0' || c>'9')
           {
            Print("TrendMap: layout values must be non-negative integers for ",id);
            return false;
           }
        }
     }
   layouts[index].id=id;
   layouts[index].x=(int)StringToInteger(coords[0]);
   layouts[index].y=(int)StringToInteger(coords[1]);
   layouts[index].w=(int)StringToInteger(coords[2]);
   layouts[index].h=(int)StringToInteger(coords[3]);
   layouts[index].caption=StringSubstr(row,split+1);
   layouts[index].background=background;
   if(layouts[index].w<3 || layouts[index].h<3)
     {
      Print("TrendMap: width and height must be at least 3 for ",id);
      return false;
     }
   return true;
  }

bool InitLayouts()
  {
   return ReadLayout(0,"sar0",LayoutSarM1,ColorSarM1) &&
          ReadLayout(1,"sar1",LayoutSarM5,ColorSarM5) &&
          ReadLayout(2,"sar2",LayoutSarM15,ColorSarM15) &&
          ReadLayout(3,"sar3",LayoutSarM30,ColorSarM30) &&
          ReadLayout(4,"sar4",LayoutSarH1,ColorSarH1) &&
          ReadLayout(5,"sar5",LayoutSarH4,ColorSarH4) &&
          ReadLayout(6,"sar6",LayoutSarD1,ColorSarD1) &&
          ReadLayout(7,"session0",LayoutSydney,ColorSydney) &&
          ReadLayout(8,"session1",LayoutTokyo,ColorTokyo) &&
          ReadLayout(9,"session2",LayoutLondon,ColorLondon) &&
          ReadLayout(10,"session3",LayoutNewYork,ColorNewYork) &&
          ReadLayout(11,"clock",LayoutClock,ColorClock) &&
          ReadLayout(32,"swap",LayoutSwap,ColorSwap) &&
          ReadLayout(12,"buyers",LayoutBuyers,ColorBuyers) &&
          ReadLayout(13,"sellers",LayoutSellers,ColorSellers) &&
          ReadLayout(14,"manualBuy",LayoutManualBuy,ColorManualBuy) &&
          ReadLayout(15,"manualSell",LayoutManualSell,ColorManualSell) &&
          ReadLayout(16,"closeProfit",LayoutCloseProfit,ColorCloseProfit) &&
          ReadLayout(17,"closeAll",LayoutCloseAll,ColorCloseAll) &&
          ReadLayout(18,"xUp",LayoutXUp,ColorXUp) &&
          ReadLayout(19,"xDown",LayoutXDown,ColorXDown) &&
          ReadLayout(20,"floating",LayoutFloating,ColorFloating) &&
          ReadLayout(21,"maxPips",LayoutMaxPips,ColorMaxPips) &&
          ReadLayout(22,"buttonB",LayoutB,ColorB) &&
          ReadLayout(23,"buttonD",LayoutD,ColorD) &&
          ReadLayout(24,"buttonX",LayoutX,ColorX) &&
          ReadLayout(25,"monitor",LayoutTarget,ColorTarget) &&
          ReadLayout(26,"signal",LayoutSignal,ColorSignal) &&
          ReadLayout(27,"action",LayoutAction,ColorAction) &&
          ReadLayout(28,"confirm",LayoutConfirm,ColorConfirm) &&
          ReadLayout(29,"cancel",LayoutCancel,ColorCancel) &&
          ReadLayout(30,"reset",LayoutReset,ColorReset) &&
          ReadLayout(31,"equity",LayoutEquity,ColorEquity);
  }

int LayoutIndex(const string id)
  {
   for(int i=0;i<ArraySize(layouts);i++)
      if(layouts[i].id==id)
         return i;
   return -1;
  }

int LayoutLeft()
  {
   return (int)MathMax(0,((int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0)-1774)/2);
  }

bool LiveCaption(const string id)
  {
   return StringFind(id,"sar")==0 || StringFind(id,"session")==0 ||
          id=="clock" || id=="floating" || id=="maxPips" || id=="monitor" ||
          id=="signal" || id=="action" || id=="equity" || id=="swap";
  }

void SetLabel(const string name,const string text,const int x,const int y,
              const color textColor,const int size=9)
  {
   if(ObjectFind(0,name)<0)
      ObjectCreate(0,name,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_COLOR,textColor);
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,size);
   ObjectSetString(0,name,OBJPROP_FONT,"Arial");
   ObjectSetString(0,name,OBJPROP_TEXT,text);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
  }

void CreateButton(const string name,const string text,const color background,const int x,
                  const int y,const int buttonWidth=300,const bool topRow=false)
  {
   string id=StringSubstr(name,StringLen(prefix));
   int index=LayoutIndex(id);
   if(index<0)
     {
      Print("TrendMap: missing button layout for ",id);
      return;
     }
   string caption=text;
   if(id=="Buy" || id=="Sell")//MAN
//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX   
      caption=_Symbol+" || "+(layouts[index].caption!="" ? layouts[index].caption : text);
   else if(layouts[index].caption!="")
      caption=LiveCaption(id) ? layouts[index].caption+" "+text : layouts[index].caption;
   color buttonColor=layouts[index].background;
   if(StringFind(id,"sar")==0 || StringFind(id,"session")==0 ||
      id=="signal" || id=="action")
      buttonColor=background;
   if(ObjectFind(0,name)<0)
      ObjectCreate(0,name,OBJ_BUTTON,0,0,0);
   ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,LayoutLeft()+layouts[index].x);
   int extra=(pickLine>=0 && (id=="reset" || id=="equity")) ? 84 : 0;
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,layouts[index].y+extra);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,layouts[index].w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,layouts[index].h);
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,buttonColor);
   ObjectSetInteger(0,name,OBJPROP_BORDER_COLOR,clrWhite);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clrWhite);
   int length=StringLen(caption);
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,length>52 ? 6 : length>42 ? 7 : length>32 ? 8 : 10);
   ObjectSetString(0,name,OBJPROP_TEXT,caption);
   ObjectSetInteger(0,name,OBJPROP_STATE,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
  }

void UpdateSarMonitors()
  {
   for(int i=0;i<7;i++)
     {
      sarDirections[i]=0;
      if(sarHandles[i]==INVALID_HANDLE || BarsCalculated(sarHandles[i])<2)
         continue;
      MqlRates candle[1];
      double sar[1];
      if(CopyRates(_Symbol,sarTimeframes[i],1,1,candle)!=1 ||
         CopyBuffer(sarHandles[i],0,1,1,sar)!=1 ||
         candle[0].time<=0 ||
         candle[0].time!=iTime(_Symbol,sarTimeframes[i],1) ||
         candle[0].close<=0 || !MathIsValidNumber(candle[0].close) ||
         sar[0]<=0 || sar[0]==EMPTY_VALUE || !MathIsValidNumber(sar[0]))
         continue;
      if(candle[0].close>sar[0])
         sarDirections[i]=1;
      else if(candle[0].close<sar[0])
         sarDirections[i]=-1;
      else
         sarDirections[i]=2;
     }
  }

void PositionSarButtons(const int width)
  {
   int left=(int)MathMax(0,(width-1774)/2);
   for(int i=0;i<7;i++)
     {
      string name=Name("sar"+IntegerToString(i));          
//xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx // ok      
      string direction=sarDirections[i]==1 ? "-BUY" :
                       sarDirections[i]==-1 ? "-SELL" :
//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX  COLOR                        
                       sarDirections[i]==2 ? "NEUTRAL" : "N/A";
      color trendColor=sarDirections[i]==1 ? SarUpColor :
                       sarDirections[i]==-1 ? SarDownColor : layouts[i].background;
      color background=(sarDirections[i]==1 || sarDirections[i]==-1) && !flashOn
                       ? FlashOffColor : trendColor;
      CreateButton(name,sarNames[i]+""+direction,background,left+i*254,8,250,true);//SAR 
      if(sarDirections[i]==1 && flashOn && SarUpColor==clrLime)
         ObjectSetInteger(0,name,OBJPROP_COLOR,clrBlue);//BLACK
//xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx  sar scan tf          
     }
  }

datetime MonthStart(const int year,const int month)
  {
   MqlDateTime date={};
   date.year=year;
   date.mon=month;
   date.day=1;
   return StructToTime(date);
  }

datetime FirstSunday(const int year,const int month)
  {
   datetime first=MonthStart(year,month);
   MqlDateTime date;
   if(first<=0 || !TimeToStruct(first,date))
      return 0;
   return first+((7-date.day_of_week)%7)*86400;
  }

datetime LastSunday(const int year,const int month)
  {
   datetime next=month==12 ? MonthStart(year+1,1) : MonthStart(year,month+1);
   MqlDateTime date;
   if(next<=0 || !TimeToStruct(next-86400,date))
      return 0;
   return next-86400-date.day_of_week*86400;
  }

bool SessionIsOpen(const int session,const datetime utc,bool &isOpen)
  {
   MqlDateTime current;
   if(utc<=0 || !TimeToStruct(utc,current))
      return false;
   int year=current.year;
   datetime sydStart=FirstSunday(year,10),sydEnd=FirstSunday(year,4);
   datetime londonStart=LastSunday(year,3),londonEnd=LastSunday(year,10);
   datetime nyStart=FirstSunday(year,3),nyEnd=FirstSunday(year,11);
   if(sydStart<=0 || sydEnd<=0 || londonStart<=0 || londonEnd<=0 ||
      nyStart<=0 || nyEnd<=0)
      return false;
   int offset=9;
   if(session==0)
      offset=(utc>=sydStart-8*3600 || utc<sydEnd-8*3600) ? 11 : 10;
   else if(session==2)
      offset=(utc>=londonStart+3600 && utc<londonEnd+3600) ? 1 : 0;
   else if(session==3)
      offset=(utc>=nyStart+7*86400+7*3600 && utc<nyEnd+6*3600) ? -4 : -5;
   MqlDateTime local;
   if(!TimeToStruct(utc+offset*3600,local))
      return false;
   isOpen=local.day_of_week>=1 && local.day_of_week<=5 &&
          local.hour>=8 && local.hour<17;
   return true;
  }

void PositionSessionButtons(const int width)
  {
   int left=(int)MathMax(0,(width-1774)/2);
   string names[4]={"SYDNEY","TOKYO","LONDON","NEW YORK"};
   int columns[4]={0,1,5,6};
   bool clockOK=!MQLInfoInteger(MQL_TESTER);
   datetime utc=clockOK ? TimeGMT() : 0;
   for(int i=0;i<4;i++)
     {
      bool isOpen=false;
      bool available=clockOK && SessionIsOpen(i,utc,isOpen);
      string state=available ? (isOpen ? "OPEN" : "CLOSED") : "N/A";
      color background=!available ? clrGray :
                       isOpen ? (flashOn ? SessionOpenColor : FlashOffColor) : layouts[7+i].background;
      string name=Name("session"+IntegerToString(i));
      CreateButton(name,names[i]+" || "+state,background,left+columns[i]*254,50,250,true);
      if(available && isOpen && flashOn && SessionOpenColor==clrLime)
         ObjectSetInteger(0,name,OBJPROP_COLOR,clrBlack);
     }
  }

void SetBox(const string name,const int x,const int y,const int boxWidth,const int boxHeight,
            const color fill,const color border)
  {
   if(ObjectFind(0,name)<0)
      ObjectCreate(0,name,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,boxWidth);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,boxHeight);
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,fill);
   ObjectSetInteger(0,name,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,name,OBJPROP_COLOR,border);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
  }

// The solid fill covers the same share of the bar as the percentage.
// Creation order matters: track, then fill, then text on top.
void DrawPowerBar(const string id,const string title,const double percent)
  {
   int index=LayoutIndex(id);
   if(index<0)
     {
      Print("TrendMap: missing power bar layout for ",id);
      return;
     }
   int x=LayoutLeft()+layouts[index].x;
   int y=layouts[index].y,w=layouts[index].w,h=layouts[index].h;
   color fill=layouts[index].background;
   bool available=percent>=0;
   SetBox(Name(id+"Track"),x,y,w,h,clrDimGray,clrWhite);
   int fillWidth=available ? (int)MathMax(1,MathRound((w-2)*percent/100.0)) : 1;
   SetBox(Name(id+"Fill"),x+1,y+1,fillWidth,h-2,
          available ? fill : clrDimGray,available ? fill : clrDimGray);
   string heading=layouts[index].caption=="" ? title : layouts[index].caption;
   string text=heading+" "+(available ? DoubleToString(percent,1)+"%" : "N/A");
   SetLabel(Name(id+"Text"),text,x+w/2,y+h/2,clrWhite,11);
   ObjectSetInteger(0,Name(id+"Text"),OBJPROP_ANCHOR,ANCHOR_CENTER);
  }

// Estimate from where price sits in the current candle's range, not real order volume.
void PositionPowerBars(const int width)
  {
   double high=iHigh(_Symbol,_Period,0);
   double low=iLow(_Symbol,_Period,0);
   double close=iClose(_Symbol,_Period,0);
   double buyers=-1,sellers=-1;
   if(low>0 && high>low && close>0)
     {
      buyers=NormalizeDouble(MathMax(0.0,MathMin(100.0,100.0*(close-low)/(high-low))),1);
      sellers=100.0-buyers;
     }
   DrawPowerBar("buyers","BUYERS POWER",buyers);
   DrawPowerBar("sellers","SELLERS POWER",sellers);
  }

string LocalClockText()
  {
   if(MQLInfoInteger(MQL_TESTER))
      return "LOCAL TIME: N/A";
   MqlDateTime local;
   if(!TimeToStruct(TimeLocal(),local))
      return "LOCAL TIME: N/A";
   string months[12]={"JAN","FEB","MAR","APR","MAY","JUN",
                      "JUL","AUG","SEP","OCT","NOV","DEC"};
   string days[7]={"SUN","MON","TUE","WED","THU","FRI","SAT"};
   if(local.mon<1 || local.mon>12 || local.day_of_week<0 || local.day_of_week>6)
      return "LOCAL TIME: N/A";
   return StringFormat("%s/%02d/%04d || %s || %02d:%02d:%02d",
                       months[local.mon-1],local.day,local.year,days[local.day_of_week],
                       local.hour,local.min,local.sec);
  }

string VolumeText(const double volume)
  {
   string text=DoubleToString(volume,8);
   while(StringLen(text)-StringFind(text,".")>3 &&
         StringSubstr(text,StringLen(text)-1,1)=="0")
      text=StringSubstr(text,0,StringLen(text)-1);
   return text;
  }

bool MonitorPositions(double &netLots,double &totalLots,double &floating)
  {
   netLots=0;
   totalLots=0;
   floating=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0)
         return false;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol ||
         (ulong)PositionGetInteger(POSITION_MAGIC)!=MagicNumber)
         continue;
      double volume=0,profit=0,swap=0;
      long type=0;
      if(!PositionGetDouble(POSITION_VOLUME,volume) ||
         !PositionGetDouble(POSITION_PROFIT,profit) ||
         !PositionGetDouble(POSITION_SWAP,swap) ||
         !PositionGetInteger(POSITION_TYPE,type))
         return false;
      totalLots+=volume;
      netLots+=(type==POSITION_TYPE_BUY ? volume : -volume);
      floating+=profit+swap;
     }
   return true;
  }

void PositionButtons()
  {
   int width=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int left=(int)MathMax(0,(width-1774)/2)+737;
   PositionSarButtons(width);
   PositionSessionButtons(width);
   PositionPowerBars(width);
   CreateButton(Name("clock"),LocalClockText(),clrGreen,0,0,400,true);
   double swapShort=SymbolInfoDouble(_Symbol,SYMBOL_SWAP_SHORT);
   double swapLong=SymbolInfoDouble(_Symbol,SYMBOL_SWAP_LONG);
   string swapText=StringFormat("SWAP || S=%.2f / L=%.2f",swapShort,swapLong);
   CreateButton(Name("swap"),swapText,ColorSwap,0,0,260,true);
   double netLots=0,totalLots=0,floating=0,equity=0;
   bool positionsOK=MonitorPositions(netLots,totalLots,floating);
   ResetLastError();
   equity=AccountInfoDouble(ACCOUNT_EQUITY);
   bool equityOK=GetLastError()==0 && MathIsValidNumber(equity);
   int moneyDigits=(int)AccountInfoInteger(ACCOUNT_CURRENCY_DIGITS);
   string equityText=equityOK ? DoubleToString(equity,moneyDigits) : "N/A";
   string netText=positionsOK ? VolumeText(netLots) : "N/A";
   string floatingText=positionsOK ? DoubleToString(floating,moneyDigits) : "N/A";
   string maxPipsText="N/A";
   if(positionsOK && equityOK && totalLots>0)
     {
      double value=equity/totalLots/10.0;
      if(MathIsValidNumber(value))
         maxPipsText=StringFormat("%03.0f",value);
     }
   CreateButton(Name("manualBuy"),"BUY",clrBlue,left-204,8,200);
   CreateButton(Name("manualSell"),"SELL",clrRed,left+304,8,200);
   CreateButton(Name("closeProfit"),"CLOSE PROFITS ONLY",clrGreen,left-204,50,200);
   CreateButton(Name("closeAll"),"CLOSE ALL (EMERGENCY)",clrGray,left+304,50,200);
   CreateButton(Name("xUp"),"X - UP",clrBlue,left-204,92,200);
   CreateButton(Name("xDown"),"X - DOWN",clrRed,left+304,92,200);
   CreateButton(Name("floating"),"FLOATING P/L: "+floatingText,clrGreen,left-204,134,200);
   CreateButton(Name("maxPips"),"MAX PIPS: "+maxPipsText,clrBlue,left+304,134,200);
   CreateButton(Name("buttonB"),"B - UPPER",clrBlue,left,8);
   CreateButton(Name("buttonD"),"D - LOWER",clrRed,left,50);
   CreateButton(Name("buttonX"),"X - REFERENCE",clrDarkGreen,left,92);
   ObjectSetInteger(0,Name("buttonB"),OBJPROP_STATE,pickLine==0);
   ObjectSetInteger(0,Name("buttonD"),OBJPROP_STATE,pickLine==2);
   ObjectSetInteger(0,Name("buttonX"),OBJPROP_STATE,pickLine==4);
   CreateButton(Name("monitor"),monitorText,clrDarkSlateGray,left,134);
   color signalBackground=signalColor==clrGray ? ColorSignal : signalColor;
   color actionBackground=actionColor==clrDarkSlateGray ? ColorAction : actionColor;
   CreateButton(Name("signal"),signalText,flashOn ? signalBackground : FlashOffColor,left,176);
   CreateButton(Name("action"),actionText,actionBackground,left,218);
   if(pickLine>=0)
     {
      CreateButton(Name("confirm"),"CONFIRM POINT",clrDarkGreen,left,260);
      CreateButton(Name("cancel"),"CANCEL",clrDimGray,left,302);
     }
   else
     {
      ObjectDelete(0,Name("confirm"));
      ObjectDelete(0,Name("cancel"));
     }
   CreateButton(Name("reset"),"CANCEL ALL SETTINGS / RESTART",clrGray,left,
                pickLine>=0 ? 344 : 260);
   CreateButton(Name("equity"),"EQUITY: "+equityText+" || NET LOT: "+netText,
                clrGreen,left,pickLine>=0 ? 386 : 302);
  }

void ResetScan()
  {
   scanCursor=0;
   highestBid=0;
   lowestAsk=0;
   haveTicks=false;
   lastAttempt=0;
   monitorText="TARGET: waiting for X";
   signalText="WAITING";
   actionText="EA: WAITING";
   signalColor=clrGray;
   actionColor=clrDarkSlateGray;
  }

bool SavePoint(const int index)
  {
   string n=IntegerToString(index);
   if(GlobalVariableSet(StateName("t"+n),0)==0 ||
      GlobalVariableSet(StateName("p"+n),pointPrice[index])==0 ||
      GlobalVariableSet(StateName("t"+n),(double)pointTime[index])==0)
     {
      statusText="Cannot save point; remove EA and check terminal storage.";
      Print("TrendMap: ",statusText," Error ",GetLastError());
      ExpertRemove();
      return false;
     }
   return true;
  }

void LoadPoints()
  {
   for(int i=0;i<4;i++)
     {
      string n=IntegerToString(i);
      if(GlobalVariableCheck(StateName("t"+n)) && GlobalVariableCheck(StateName("p"+n)))
        {
         pointTime[i]=(datetime)GlobalVariableGet(StateName("t"+n));
         pointPrice[i]=GlobalVariableGet(StateName("p"+n));
        }
     }
   if(GlobalVariableCheck(StateName("xt")) && GlobalVariableCheck(StateName("xp")))
     {
      selectedXTime=(datetime)GlobalVariableGet(StateName("xt"));
      selectedXPrice=GlobalVariableGet(StateName("xp"));
     }
   if(GlobalVariableCheck(StateName("xoff")))
      xOffsetPoints=(int)GlobalVariableGet(StateName("xoff"));
  }

bool SaveX()
  {
   if(GlobalVariableSet(StateName("xt"),0)==0 ||
      GlobalVariableSet(StateName("xp"),selectedXPrice)==0 ||
      GlobalVariableSet(StateName("xt"),(double)selectedXTime)==0)
     {
      statusText="Cannot save X; remove EA and check terminal storage.";
      Print("TrendMap: ",statusText," Error ",GetLastError());
      ExpertRemove();
      return false;
     }
   return true;
  }

void DrawLine(const int first,const string name,const color lineColor)
  {
   if(pointTime[first]==0 || pointTime[first+1]==0)
     {
      ObjectDelete(0,name);
      return;
     }
   if(ObjectFind(0,name)<0)
      ObjectCreate(0,name,OBJ_TREND,0,pointTime[first],pointPrice[first],
                   pointTime[first+1],pointPrice[first+1]);
   else
     {
      ObjectMove(0,name,0,pointTime[first],pointPrice[first]);
      ObjectMove(0,name,1,pointTime[first+1],pointPrice[first+1]);
     }
   ObjectSetInteger(0,name,OBJPROP_COLOR,lineColor);
   ObjectSetInteger(0,name,OBJPROP_STYLE,STYLE_DASH);
   ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,true);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
  }

string PointDescription(const int index)
  {
   if(pointTime[index]==0)
      return "--";
   int shift=iBarShift(_Symbol,_Period,pointTime[index],false);
   string lookback=(shift>=0 ? IntegerToString(shift) : "unavailable");
   return lookback+" @ "+DoubleToString(pointPrice[index],_Digits);
  }

void Render()
  {
   PositionButtons();
   DrawLine(0,Name("lineB"),clrDodgerBlue);
   DrawLine(2,Name("lineD"),clrRed);
   if(selectedXTime>0 && selectedXPrice>0)
     {
      // selectedXTime stays fixed (history start); only the label follows the candle.
      datetime labelTime=(AutoFollowX ? (datetime)MathMax(selectedXTime,iTime(_Symbol,_Period,0))
                                      : selectedXTime);
      if(ObjectFind(0,Name("intersection"))<0)
         ObjectCreate(0,Name("intersection"),OBJ_TEXT,0,labelTime,selectedXPrice);
      else
         ObjectMove(0,Name("intersection"),0,labelTime,selectedXPrice);
      ObjectSetString(0,Name("intersection"),OBJPROP_TEXT,AutoFollowX ? " X (auto)" : " X (selected)");
      ObjectSetInteger(0,Name("intersection"),OBJPROP_COLOR,clrLime);
      ObjectSetInteger(0,Name("intersection"),OBJPROP_SELECTABLE,false);
     }
   else
      ObjectDelete(0,Name("intersection"));
   int labelY=(pickLine>=0 ? 520 : 436);
   SetLabel(Name("table1"),"B lookbacks: "+PointDescription(0)+" | "+PointDescription(1),10,labelY,clrDodgerBlue);
   SetLabel(Name("table2"),"D lookbacks: "+PointDescription(2)+" | "+PointDescription(3),10,labelY+16,clrTomato);
   string setup=(selectedXTime>0 && selectedXPrice>0 ? "SETUP SUCCESSFUL" : "SETUP IN PROGRESS");
   SetLabel(Name("setup"),setup,10,labelY+32,clrLime);
   SetLabel(Name("status"),statusText,10,labelY+48,clrWhite);
   SetLabel(Name("result"),resultText,10,labelY+64,clrYellow);
   ChartRedraw();
  }

bool LinesReady(double &dSlope)
  {
   for(int i=0;i<4;i++)
      if(pointTime[i]==0)
         return false;
   double dDelta=(double)(pointTime[3]-pointTime[2]);
   if(pointTime[1]==pointTime[0] || dDelta==0)
      return false;
   dSlope=(pointPrice[3]-pointPrice[2])/dDelta;
   return MathIsValidNumber(dSlope);
  }

uint HashText(const string text)
  {
   uint hash=2166136261;
   for(int i=0;i<StringLen(text);i++)
     {
      hash^=(uint)StringGetCharacter(text,i);
      hash*=16777619;
     }
   return hash;
  }

string StrategyKey()
  {
   string identity=AccountInfoString(ACCOUNT_SERVER)+"|"+
                   IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"|"+
                   _Symbol;
   return "TM3_"+IntegerToString((long)HashText(identity))+"_"+IntegerToString((long)MagicNumber);
  }

bool CheckPositions(int &count)
  {
   count=0;
   if((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
     {
      statusText="Automatic trading requires a hedging account.";
      return false;
     }
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0)
        {
         statusText="Cannot inspect existing positions; entry blocked.";
         return false;
        }
      if(PositionGetString(POSITION_SYMBOL)==_Symbol &&
         (ulong)PositionGetInteger(POSITION_MAGIC)==MagicNumber)
         count++;
     }
   return true;
  }

bool UpdateHistory(const double intersectionTime,const MqlTick &currentTick)
  {
   long last=currentTick.time_msc;
   if(scanCursor==0)
      scanCursor=(long)MathCeil(intersectionTime*1000.0);
   // Process bounded chunks so a distant intersection does not freeze the chart.
   for(int chunk=0;chunk<4 && scanCursor<=last;chunk++)
     {
      long end=(long)MathMin((double)last,(double)(scanCursor+3600000-1));
      MqlTick ticks[];
      ResetLastError();
      int count=CopyTicksRange(_Symbol,ticks,COPY_TICKS_INFO,(ulong)scanCursor,(ulong)end);
      int error=GetLastError();
      if(count<0 || error!=0)
        {
         statusText="Tick history unavailable: error "+IntegerToString(error);
         return false;
        }
      for(int i=0;i<count;i++)
        {
         if(ticks[i].bid<=0 || ticks[i].ask<=0)
            continue;
         if(!haveTicks)
           {
            highestBid=ticks[i].bid;
            lowestAsk=ticks[i].ask;
            haveTicks=true;
           }
         else
           {
            highestBid=MathMax(highestBid,ticks[i].bid);
            lowestAsk=MathMin(lowestAsk,ticks[i].ask);
           }
        }
      if(end==last)
        {
         // Repeat the last millisecond on the next call: multiple ticks can share it.
         scanCursor=end;
         break;
        }
      scanCursor=end+1;
     }
   if(scanCursor<last)
     {
      statusText="Loading tick history since X...";
      return false;
     }
   if(!haveTicks)
     {
      statusText="No valid bid/ask tick history since X.";
      return false;
     }
   return true;
  }

double PriceUp(const double value,const double tickSize)
  {
   return NormalizeDouble(MathCeil(value/tickSize-1e-10)*tickSize,_Digits);
  }

double PriceDown(const double value,const double tickSize)
  {
   return NormalizeDouble(MathFloor(value/tickSize+1e-10)*tickSize,_Digits);
  }

string LotText()
  {
   string text=DoubleToString(FixedLots,8);
   while(StringLen(text)>3 &&
         StringSubstr(text,StringLen(text)-1,1)=="0" &&
         StringLen(text)-StringFind(text,".")>3)
      text=StringSubstr(text,0,StringLen(text)-1);
   return text;
  }

bool SendEntry(const bool buy,const double level,const MqlTick &tick,const string key)
  {
   double tickSize=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   double minVolume=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double maxVolume=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double volumeStep=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(tickSize<=0 || volumeStep<=0 || FixedLots<minVolume || FixedLots>maxVolume ||
      MathAbs(FixedLots/volumeStep-MathRound(FixedLots/volumeStep))>1e-7)
     {
      statusText="Invalid trade size or symbol trading parameters.";
      return false;
     }
   int stopLevel=(int)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
   double minimum=stopLevel*_Point;
   double entry=(buy ? tick.ask : tick.bid);
   if(EntryType==ENTRY_LIMIT)
     {
      double buffer=MathMax(LimitDistancePoints,stopLevel)*_Point;
      entry=buy ? PriceDown(MathMin(level,tick.bid-buffer),tickSize)
                : PriceUp(MathMax(level,tick.ask+buffer),tickSize);
     }
   double sl=buy ? PriceDown(entry-StopLossPoints*_Point,tickSize)
                 : PriceUp(entry+StopLossPoints*_Point,tickSize);
   double tp=buy ? PriceUp(entry+TakeProfitPoints*_Point,tickSize)
                 : PriceDown(entry-TakeProfitPoints*_Point,tickSize);
   if(sl<=0 || tp<=0 ||
      (EntryType==ENTRY_MARKET &&
       (buy ? (tick.bid-sl<minimum || tp-tick.bid<minimum)
            : (sl-tick.ask<minimum || tick.ask-tp<minimum))) ||
      (EntryType==ENTRY_LIMIT &&
       (MathAbs(entry-sl)<minimum || MathAbs(tp-entry)<minimum)))
     {
      statusText="SL/TP violates the broker's minimum stop distance.";
      return false;
     }
   // Serialize position checks and candle reservations across charts in this terminal.
   int lock=FileOpen(key+".lock",FILE_READ|FILE_WRITE|FILE_BIN|FILE_COMMON);
   if(lock==INVALID_HANDLE)
     {
      statusText="Cannot acquire trade lock: "+IntegerToString(GetLastError());
      return false;
     }
   string haltKey=key+"_halt";
   string candleKey=key+"_"+IntegerToString((int)_Period);
   double lastCandle=GlobalVariableCheck(candleKey) ? GlobalVariableGet(candleKey) : 0;
   if(GlobalVariableCheck(haltKey) && GlobalVariableGet(haltKey)>0)
     {
      statusText="Order outcome uncertain; trading halted. Check account.";
      FileClose(lock);
      return false;
     }
   int count=0;
   if(!CheckPositions(count))
     {
      FileClose(lock);
      return false;
     }
   if(count>=MaxPositions)
     {
      statusText="Maximum open positions reached.";
      FileClose(lock);
      return false;
     }
   datetime candle=iTime(_Symbol,_Period,0);
   if(candle<=0 || (double)candle<=lastCandle)
     {
      statusText="Waiting for the next chart candle.";
      FileClose(lock);
      return false;
     }
   ResetLastError();
   if(GlobalVariableSet(candleKey,(double)candle)==0)
     {
      statusText="Cannot reserve this candle: "+IntegerToString(GetLastError());
      FileClose(lock);
      return false;
     }
   GlobalVariablesFlush();
   bool sent=false;
   if(EntryType==ENTRY_MARKET)
      sent=buy ? trade.Buy(FixedLots,_Symbol,0,sl,tp,"EXPREXX")
               : trade.Sell(FixedLots,_Symbol,0,sl,tp,"EXPRESS");
   else
      sent=buy ? trade.BuyLimit(FixedLots,entry,_Symbol,sl,tp,ORDER_TIME_GTC,0,"EXPREXX")
               : trade.SellLimit(FixedLots,entry,_Symbol,sl,tp,ORDER_TIME_GTC,0,"EXPRESS");// MAN
   uint result=trade.ResultRetcode();
   bool accepted=sent && (result==TRADE_RETCODE_DONE || result==TRADE_RETCODE_PLACED ||
                          result==TRADE_RETCODE_DONE_PARTIAL);
   if(!accepted)
     {
      bool uncertain=(result==0 || result==TRADE_RETCODE_TIMEOUT ||
                      result==TRADE_RETCODE_CONNECTION || result==TRADE_RETCODE_ERROR);
      if(uncertain)
        {
         if(GlobalVariableSet(haltKey,1)==0)
           {
            Print("TrendMap: cannot persist halt state; removing EA. Check the account and do not restart trading.");
            ExpertRemove();
           }
         GlobalVariablesFlush();
         Print("TrendMap: order outcome uncertain; trading halted. Check the account.");
        }
      else if(GlobalVariableSet(candleKey,lastCandle)==0)
         Print("TrendMap: could not release candle reservation: ",GetLastError());
      GlobalVariablesFlush();
      FileClose(lock);
      statusText="Order rejected: "+trade.ResultRetcodeDescription();
      Print("TrendMap: ",statusText," (",result,")");
      return false;
     }
   FileClose(lock);
   statusText="Order accepted; waiting for next chart candle.";
   Print("TrendMap: ",statusText);
   return true;
  }

void Process()
  {
   if(pickLine>=0)
      return;
   signalText="WAITING";
   actionText="EA: WAITING";
   signalColor=clrGray;
   actionColor=clrDarkSlateGray;
   double dSlope;
   if(!LinesReady(dSlope))
     {
      statusText=(pointTime[0]>0 && pointTime[1]>0 ?
                  "UPPER DONE - Press D to place the two lower points." :
                  "Step 1: Press B to place the two upper points.");
      monitorText="TARGET: select B and D";
      Render();
      return;
     }
   if(selectedXTime<=0 || selectedXPrice<=0)
     {
      statusText="LOWER DONE - Press X to place the trade reference point.";
      monitorText="TARGET: select X";
      Render();
      return;
     }
   if(AutoFollowX)
     {
      double open=iOpen(_Symbol,_Period,0);
      if(open>0)
         selectedXPrice=NormalizeDouble(open+xOffsetPoints*_Point,_Digits);
     }
   // Keep X visible on the waiting button even while data is still loading.
   actionText=_Symbol+" || WAIT || X "+DoubleToString(selectedXPrice,_Digits)+" || LOT = "+LotText();
   string key=StrategyKey();
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick) || tick.bid<=0 || tick.ask<=0)
     {
      statusText="Waiting for a valid market quote.";
      monitorText="TARGET: waiting for quote";
      Render();
      return;
     }
   if((double)tick.time_msc<(double)selectedXTime*1000.0)
     {
      statusText="Waiting for the selected X time.";
      monitorText="TARGET: waiting for X time";
      Render();
      return;
     }
   if(!UpdateHistory((double)selectedXTime,tick))
     {
      monitorText="TARGET: loading history";
      Render();
      return;
     }
   double fast[1],slow[1];
   if(CopyBuffer(fastHandle,0,EmaCandleIndex,1,fast)!=1 ||
      CopyBuffer(slowHandle,0,EmaCandleIndex,1,slow)!=1)
     {
      statusText="Waiting for EMA history.";
      monitorText="TARGET: waiting for EMA";
      Render();
      return;
     }
   double dNow=pointPrice[2]+dSlope*((double)tick.time_msc/1000.0-(double)pointTime[2]);
   double fraction=EntryPercent/100.0;
   bool buy=fast[0]>slow[0];
   bool sell=fast[0]<slow[0];
   if(buy || sell)
     {
      actionColor=buy ? clrBlue : clrRed;
     }
   else
      actionText="EA: NO TREND";
   double level=0;
   double currentPercent=0;
   bool signal=false;
   if(sell && highestBid>dNow)
     {
      level=dNow+fraction*(highestBid-dNow);
      currentPercent=100.0*(tick.bid-dNow)/(highestBid-dNow);
      // Auto X with no offset enters without waiting for price to revisit the open.
      signal=tick.bid>=level && tick.bid>dNow &&
             (AutoFollowX ? (xOffsetPoints==0 || tick.bid>=selectedXPrice)
                          : tick.bid>selectedXPrice);
     }
   else if(buy && lowestAsk<dNow)
     {
      level=dNow-fraction*(dNow-lowestAsk);
      currentPercent=100.0*(dNow-tick.ask)/(dNow-lowestAsk);
      signal=tick.ask<=level && tick.ask<dNow &&
             (AutoFollowX ? (xOffsetPoints==0 || tick.bid<=selectedXPrice)
                          : tick.ask<selectedXPrice);
     }
   monitorText=(level>0 ?
                "TARGET "+DoubleToString(EntryPercent,1)+"% @ "+DoubleToString(level,_Digits)+
                "  |  NOW "+DoubleToString(currentPercent,1)+"%" :
                "TARGET "+DoubleToString(EntryPercent,1)+"%  |  zone not available");
   int count=0;
   bool positionsOK=CheckPositions(count);
   bool halted=GlobalVariableCheck(key+"_halt") && GlobalVariableGet(key+"_halt")>0;
   datetime candle=iTime(_Symbol,_Period,0);
   string candleKey=key+"_"+IntegerToString((int)_Period);
   bool candleReady=candle>0 && (!GlobalVariableCheck(candleKey) || (double)candle>GlobalVariableGet(candleKey));
   bool permissions=TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) &&
                    MQLInfoInteger(MQL_TRADE_ALLOWED) &&
                    AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) &&
                    AccountInfoInteger(ACCOUNT_TRADE_EXPERT);
   if(positionsOK)
      statusText=(buy ? "UP" : sell ? "DOWN" : "NO TREND")+
                 " | D "+DoubleToString(dNow,_Digits)+
                 " | X "+DoubleToString(selectedXPrice,_Digits)+
                 " | positions "+IntegerToString(count)+"/"+IntegerToString(MaxPositions)+
                 (halted ? " | HALTED: check account" :
                  !EnableTrading ? " | trading disabled" :
                  autoPaused ? " | AUTO PAUSED: confirm a new X" :
                  !permissions ? " | trading not permitted" :
                  count>=MaxPositions ? " | maximum positions reached" :
                  !candleReady ? " | waiting for next candle" :
                  !signal ? " | waiting for entry zone" : " | signal ready");
   bool allowed=EnableTrading && permissions && !halted && positionsOK &&
                count<MaxPositions && candleReady && !autoPaused;
   string actionState="WAIT";
   if(signal && allowed)
     {
      signalText=buy ? "BUY NOW" : "SELL NOW";
      signalColor=buy ? clrGreen : clrRed;
      actionState="NOW";
     }
   if(signal && allowed && TimeCurrent()-lastAttempt>=10)
     {
      lastAttempt=TimeCurrent();
      if(!SendEntry(buy,level,tick,key))
        {
         signalText="WAITING";
         signalColor=clrGray;
         actionState="WAIT";
        }
      else
         actionState="SENT";
     }
   if(buy || sell)
      actionText=_Symbol+" || "+(buy ? "BUY " : "SELL ")+actionState+" || X "+
                 DoubleToString(selectedXPrice,_Digits)+" || LOT = "+LotText();
   Render();
  }

double ChannelVolume()
  {
   double volume=ChannelFixedLot;
   if(ChannelUseOptimizedLot)
     {
      double equity=AccountInfoDouble(ACCOUNT_EQUITY);
      volume=(equity*ChannelOptimizedLotPercent)/100.0/1000.0;
      if(volume<0.01)
         volume=0.01;
     }
   double minVolume=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double maxVolume=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   double allowedMaximum=MathMin(ChannelMaxLot,maxVolume);
   if(!MathIsValidNumber(volume) || minVolume<=0 || allowedMaximum<minVolume || step<=0)
      return 0;
   volume=MathMax(volume,minVolume);
   volume=MathMin(volume,allowedMaximum);
   volume=MathFloor(volume/step+1e-8)*step;
   if(volume+1e-8<minVolume || volume>allowedMaximum+1e-8)
      return 0;
   int digits=0;
   double scaledStep=step;
   while(digits<8 && MathAbs(scaledStep-MathRound(scaledStep))>1e-8)
     {
      scaledStep*=10.0;
      digits++;
     }
   return NormalizeDouble(MathMax(volume,minVolume),digits);
  }

int ChannelSideOrderCount(const bool buy)
  {
   int count=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0)
         continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol ||
         (ulong)PositionGetInteger(POSITION_MAGIC)!=ChannelMagicNumber)
         continue;
      long type=PositionGetInteger(POSITION_TYPE);
      if((buy && type==POSITION_TYPE_BUY) || (!buy && type==POSITION_TYPE_SELL))
         count++;
     }
   for(int i=OrdersTotal()-1;i>=0;i--)
     {
      ulong ticket=OrderGetTicket(i);
      if(ticket==0)
         continue;
      if(OrderGetString(ORDER_SYMBOL)!=_Symbol ||
         (ulong)OrderGetInteger(ORDER_MAGIC)!=ChannelMagicNumber)
         continue;
      long type=OrderGetInteger(ORDER_TYPE);
      if((buy && (type==ORDER_TYPE_BUY_LIMIT || type==ORDER_TYPE_BUY_STOP ||
                  type==ORDER_TYPE_BUY_STOP_LIMIT)) ||
         (!buy && (type==ORDER_TYPE_SELL_LIMIT || type==ORDER_TYPE_SELL_STOP ||
                   type==ORDER_TYPE_SELL_STOP_LIMIT)))
         count++;
     }
   return count;
  }

bool ChannelTradeAccepted(const bool sent)
  {
   uint result=channelTrade.ResultRetcode();
   return sent && (result==TRADE_RETCODE_DONE || result==TRADE_RETCODE_PLACED ||
                   result==TRADE_RETCODE_DONE_PARTIAL);
  }

void PlaceChannelOrder(const bool buy,const datetime barTime)
  {
   channelLastEntryBar=barTime;
   int maxPositions=buy ? ChannelMaxBuyPositions : ChannelMaxSellPositions;
   if(maxPositions==0)
      return;
   if(ChannelSideOrderCount(buy)>=maxPositions)
      return;
   if((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=
      ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
     {
      Print("Channel SAR: automatic entries require a hedging account.");
      return;
     }

   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick) || tick.bid<=0 || tick.ask<=0)
     {
      Print("Channel SAR: no valid market quote; entry skipped.");
      return;
     }
   double spreadPoints=(tick.ask-tick.bid)/_Point;
   if(ChannelUseSpreadProtection && spreadPoints>ChannelMaxSpreadPoints)
     {
      PrintFormat("Channel SAR: spread %.1f points exceeds maximum %d; entry skipped.",
                  spreadPoints,ChannelMaxSpreadPoints);
      return;
     }
   double volume=ChannelVolume();
   double tickSize=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   if(volume<=0 || tickSize<=0)
     {
      Print("Channel SAR: invalid symbol lot or tick-size settings; entry skipped.");
      return;
     }

   double entry=buy ? tick.ask : tick.bid;
   if(ChannelUseLimitOrders)
     {
      if(ChannelEntryDistancePoints<=0)
        {
         Print("Channel SAR: limit order distance must be greater than zero.");
         return;
        }
      entry=buy ? PriceDown(tick.ask-ChannelEntryDistancePoints*_Point,tickSize)
                : PriceUp(tick.bid+ChannelEntryDistancePoints*_Point,tickSize);
      int minStopPoints=(int)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
      if(entry<=0 || (buy ? tick.ask-entry : entry-tick.bid)<minStopPoints*_Point)
        {
         Print("Channel SAR: limit price is inside the broker's minimum distance.");
         return;
        }
     }

   double sl=0,tp=0;
   if(ChannelUseStopLoss)
      sl=buy ? PriceDown(entry-ChannelStopLossPoints*_Point,tickSize)
             : PriceUp(entry+ChannelStopLossPoints*_Point,tickSize);
   if(ChannelUseTakeProfit)
      tp=buy ? PriceUp(entry+ChannelTakeProfitPoints*_Point,tickSize)
             : PriceDown(entry-ChannelTakeProfitPoints*_Point,tickSize);
   int minStopPoints=(int)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
   double minStopDistance=minStopPoints*_Point;
   if((sl>0 && (buy ? entry-sl : sl-entry)<minStopDistance) ||
      (tp>0 && (buy ? tp-entry : entry-tp)<minStopDistance))
     {
      Print("Channel SAR: SL or TP is inside the broker's minimum stop distance.");
      return;
     }

   bool sent=false;
   if(ChannelUseLimitOrders)
      sent=buy ? channelTrade.BuyLimit(volume,entry,_Symbol,sl,tp,ORDER_TIME_GTC,0,
                                       "Channel SAR BUY")
               : channelTrade.SellLimit(volume,entry,_Symbol,sl,tp,ORDER_TIME_GTC,0,
                                        "Channel SAR SELL");
   else
      sent=buy ? channelTrade.Buy(volume,_Symbol,0,sl,tp,"Channel SAR BUY")
               : channelTrade.Sell(volume,_Symbol,0,sl,tp,"Channel SAR SELL");
   if(!ChannelTradeAccepted(sent))
      Print("Channel SAR: ",buy ? "BUY" : "SELL"," order failed: ",
            channelTrade.ResultRetcodeDescription());
   else
      Print("Channel SAR: ",buy ? "BUY" : "SELL"," order accepted; lot ",
            DoubleToString(volume,8),", signal candle ",
            TimeToString(barTime,TIME_DATE|TIME_MINUTES),".");
  }

void ProcessChannelEngine()
  {
   if(!ChannelTradingEnabled || channelSarHandle==INVALID_HANDLE)
      return;
   datetime currentBar=iTime(_Symbol,ChannelSignalTimeframe,0);
   if(currentBar<=0 || currentBar==channelLastEntryBar)
      return;
   MqlRates candle[1];
   double sar[1];
   if(CopyRates(_Symbol,ChannelSignalTimeframe,1,1,candle)!=1 ||
      CopyBuffer(channelSarHandle,0,1,1,sar)!=1 ||
      candle[0].time<=0 || candle[0].close<=0 ||
      !MathIsValidNumber(candle[0].close) || sar[0]<=0 ||
      sar[0]==EMPTY_VALUE || !MathIsValidNumber(sar[0]))
      return;
   if(candle[0].close>sar[0])
      PlaceChannelOrder(true,currentBar);
   else if(candle[0].close<sar[0])
      PlaceChannelOrder(false,currentBar);
  }

void ManageChannelTrailing()
  {
   if(!ChannelTradingEnabled || !ChannelUseTrailingStop)
      return;
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick) || tick.bid<=0 || tick.ask<=0)
      return;
   double tickSize=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   if(tickSize<=0)
      return;
   double minStopDistance=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)*_Point;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0)
         continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol ||
         PositionGetInteger(POSITION_MAGIC)!=ChannelMagicNumber)
         continue;
      long type=PositionGetInteger(POSITION_TYPE);
      double open=PositionGetDouble(POSITION_PRICE_OPEN);
      double oldSL=PositionGetDouble(POSITION_SL);
      double tp=PositionGetDouble(POSITION_TP);
      double profitPoints=type==POSITION_TYPE_BUY ? (tick.bid-open)/_Point
                                                  : (open-tick.ask)/_Point;
      if(profitPoints<ChannelTrailActivationPoints)
         continue;
      double newSL=type==POSITION_TYPE_BUY
                   ? PriceDown(tick.bid-ChannelTrailDistancePoints*_Point,tickSize)
                   : PriceUp(tick.ask+ChannelTrailDistancePoints*_Point,tickSize);
      if(newSL<=0 ||
         (type==POSITION_TYPE_BUY && tick.bid-newSL<minStopDistance) ||
         (type==POSITION_TYPE_SELL && newSL-tick.ask<minStopDistance))
         continue;
      bool improve=type==POSITION_TYPE_BUY
                   ? (oldSL==0 || newSL-oldSL>=ChannelTrailStepPoints*_Point)
                   : (oldSL==0 || oldSL-newSL>=ChannelTrailStepPoints*_Point);
      if(!improve)
         continue;
      if(!channelTrade.PositionModify(ticket,newSL,tp) ||
         channelTrade.ResultRetcode()!=TRADE_RETCODE_DONE)
         Print("Channel SAR: trailing stop update failed for #",ticket,": ",
               channelTrade.ResultRetcodeDescription());
     }
  }

int OnInit()
  {
   if(!InitLayouts())
      return INIT_PARAMETERS_INCORRECT;
   if(FixedLots<=0 || EntryPercent<0 || EntryPercent>100 || MaxPositions<1 ||
      LimitDistancePoints<0 || XStepPoints<=0 || StopLossPoints<=0 || TakeProfitPoints<=0 ||
      EmaFastPeriod<=0 || EmaSlowPeriod<=0 || EmaCandleIndex<1 || DeviationPoints<0)
     {
      Print("TrendMap: invalid input settings.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(ChannelMagicNumber==MagicNumber ||
      ChannelSarStep<=0 || ChannelSarMaximum<=ChannelSarStep ||
      ChannelEntryDistancePoints<0 || ChannelStopLossPoints<0 ||
      ChannelTakeProfitPoints<0 || ChannelFixedLot<=0 || ChannelMaxLot<=0 ||
      ChannelOptimizedLotPercent<=0 || ChannelMaxBuyPositions<0 ||
      ChannelMaxSellPositions<0 || ChannelMaxSpreadPoints<0 ||
      ChannelSlippagePoints<0 || ChannelTrailActivationPoints<0 ||
      ChannelTrailDistancePoints<=0 || ChannelTrailStepPoints<=0 ||
      (ChannelUseLimitOrders && ChannelEntryDistancePoints==0) ||
      (ChannelUseSpreadProtection && ChannelMaxSpreadPoints==0) ||
      (ChannelUseStopLoss && ChannelStopLossPoints==0) ||
      (ChannelUseTakeProfit && ChannelTakeProfitPoints==0))
     {
      Print("Channel SAR: invalid input settings or magic number is not separate.");
      return INIT_PARAMETERS_INCORRECT;
     }
   prefix="TrendMap_"+IntegerToString(ChartID())+"_";
   string stateIdentity=AccountInfoString(ACCOUNT_SERVER)+"|"+
                        IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"|"+
                        _Symbol+"|"+IntegerToString((int)_Period)+"|"+
                        IntegerToString((long)MagicNumber);
   statePrefix="TM3S_"+IntegerToString(ChartID())+"_"+
               IntegerToString((long)HashText(stateIdentity))+"_";
   fastHandle=iMA(_Symbol,EmaTimeframe,EmaFastPeriod,0,MODE_EMA,PRICE_CLOSE);
   slowHandle=iMA(_Symbol,EmaTimeframe,EmaSlowPeriod,0,MODE_EMA,PRICE_CLOSE);
   if(fastHandle==INVALID_HANDLE || slowHandle==INVALID_HANDLE)
     {
      Print("TrendMap: cannot create EMA handles: ",GetLastError());
      return INIT_FAILED;
     }
   for(int i=0;i<7;i++)
     {
      ResetLastError();
      sarHandles[i]=iSAR(_Symbol,sarTimeframes[i],0.02,0.2);
      if(sarHandles[i]==INVALID_HANDLE)
         Print("TrendMap: cannot create ",sarNames[i]," SAR monitor: ",GetLastError());
     }
   if(ChannelTradingEnabled)
     {
      ResetLastError();
      channelSarHandle=iSAR(_Symbol,ChannelSignalTimeframe,
                            ChannelSarStep,ChannelSarMaximum);
      if(channelSarHandle==INVALID_HANDLE)
        {
         Print("Channel SAR: cannot create entry indicator: ",GetLastError());
         return INIT_FAILED;
        }
     }
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(DeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   channelTrade.SetExpertMagicNumber((ulong)ChannelMagicNumber);
   channelTrade.SetDeviationInPoints(ChannelUseSlippage ? ChannelSlippagePoints : 0);
   channelTrade.SetTypeFillingBySymbol(_Symbol);
   LoadPoints();
   autoPaused=GlobalVariableCheck(StateName("pause"));
   ResetScan();
   UpdateSarMonitors();
   EventSetTimer(1);
   Render();
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(fastHandle!=INVALID_HANDLE) IndicatorRelease(fastHandle);
   if(slowHandle!=INVALID_HANDLE) IndicatorRelease(slowHandle);
   if(channelSarHandle!=INVALID_HANDLE) IndicatorRelease(channelSarHandle);
   for(int i=0;i<7;i++)
      if(sarHandles[i]!=INVALID_HANDLE) IndicatorRelease(sarHandles[i]);
   ObjectsDeleteAll(0,prefix);
  }

void OnTick()
  {
   ProcessChannelEngine();
   ManageChannelTrailing();
   Process();
  }
void OnTimer()
  {
   flashOn=!flashOn;
   UpdateSarMonitors();
   ProcessChannelEngine();
   ManageChannelTrailing();
   if(pickLine>=0)
      Render();
   else
      Process();
  }

bool PlaceMarker()
  {
   int width=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int height=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   int window=0;
   datetime when;
   double price;
   int buttonLeft=(int)MathMax(0,(width-1774)/2)+737;
   int markerX=(width>340 ? (int)MathMin(width-15,buttonLeft+320) : width/2);
   int markerY=(width>340 ? height/2 : (int)MathMin(height-15,360));
   if(!ChartXYToTimePrice(0,markerX,markerY,window,when,price) || window!=0 || price<=0)
     {
      statusText="Cannot place marker; expand the main chart and try again.";
      return false;
     }
   ObjectDelete(0,Name("marker"));
   if(!ObjectCreate(0,Name("marker"),OBJ_ARROW,0,when,price))
     {
      statusText="Cannot create draggable marker: "+IntegerToString(GetLastError());
      return false;
     }
   ObjectSetInteger(0,Name("marker"),OBJPROP_ARROWCODE,159);
   ObjectSetInteger(0,Name("marker"),OBJPROP_ANCHOR,ANCHOR_BOTTOM);
   ObjectSetInteger(0,Name("marker"),OBJPROP_COLOR,pickLine==0 ? clrDodgerBlue : pickLine==2 ? clrRed : clrLime);
   ObjectSetInteger(0,Name("marker"),OBJPROP_WIDTH,4);
   ObjectSetInteger(0,Name("marker"),OBJPROP_SELECTABLE,true);
   ObjectSetInteger(0,Name("marker"),OBJPROP_SELECTED,true);
   ObjectSetInteger(0,Name("marker"),OBJPROP_ZORDER,20);
   markerDragged=false;
   return true;
  }

void StartSelection(const int line)
  {
   if(pickLine>=0)
     {
      statusText="Finish dragging and confirm the current point first.";
      return;
     }
   if(line==2 && (pointTime[0]==0 || pointTime[1]==0))
     {
      statusText="First press B and confirm both upper points.";
      return;
     }
   double slope;
   if(line==4 && !LinesReady(slope))
     {
      statusText="First confirm both upper and both lower points.";
      return;
     }
   pickLine=line;
   pickCount=0;
   signalText="WAITING";
   actionText="EA: SETTING UP";
   signalColor=clrGray;
   selectedXTime=0;
   selectedXPrice=0;
   if(!SaveX())
      return;
   if(line==0 || line==2)
     {
      for(int i=line;i<4;i++)
        {
         pointTime[i]=0;
         pointPrice[i]=0;
         if(!SavePoint(i))
            return;
        }
     }
   ResetScan();
   if(!PlaceMarker())
     {
      pickLine=-1;
      return;
     }
   statusText=(line==4 ? "Drag the GREEN X marker to the trade point, then CONFIRM." :
               line==0 ? "Drag BLUE marker to upper candle point 1, then CONFIRM." :
                         "Drag RED marker to lower candle point 1, then CONFIRM.");
  }

void ConfirmMarker()
  {
   if(pickLine<0)
      return;
   if(!markerDragged || ObjectFind(0,Name("marker"))<0)
     {
      statusText="Drag the marker to the desired point before confirming.";
      return;
     }
   datetime when=(datetime)ObjectGetInteger(0,Name("marker"),OBJPROP_TIME,0);
   double price=ObjectGetDouble(0,Name("marker"),OBJPROP_PRICE,0);
   if(when<=0 || price<=0 || !MathIsValidNumber(price))
     {
      statusText="Invalid marker location; drag it onto the main chart.";
      return;
     }
   if(pickLine==4)
     {
      selectedXTime=when;
      selectedXPrice=price;
      if(!SaveX())
         return;
      xOffsetPoints=0;
      GlobalVariableDel(StateName("xoff"));
      autoPaused=false;
      GlobalVariableDel(StateName("pause"));
      ObjectDelete(0,Name("marker"));
      pickLine=-1;
      ResetScan();
      statusText="SETUP SUCCESSFUL. Monitoring the selected X and target.";
      Alert("TrendMap: setup was successful. Trading follows your EA settings.");
      return;
     }
   int bar=iBarShift(_Symbol,_Period,when,false);
   int seconds=PeriodSeconds(_Period);
   if(bar<0 || seconds<=0 || when>=iTime(_Symbol,_Period,bar)+seconds)
     {
      statusText="Move the marker onto a candle before confirming.";
      return;
     }
   if(pickCount==1 && bar==iBarShift(_Symbol,_Period,pointTime[pickLine],false))
     {
      statusText="The second point must be on a different candle.";
      return;
     }
   int index=pickLine+pickCount;
   pointTime[index]=when;
   pointPrice[index]=price;
   if(!SavePoint(index))
      return;
   ObjectDelete(0,Name("marker"));
   pickCount++;
   if(pickCount==1)
     {
      if(!PlaceMarker())
         return;
      statusText=(pickLine==0 ?
                  "Drag BLUE marker to upper candle point 2, then CONFIRM." :
                  "Drag RED marker to lower candle point 2, then CONFIRM.");
     }
   else
     {
      int completed=pickLine;
      pickLine=-1;
      if(completed==0)
         statusText="UPPER DONE - Press D to place the two lower points.";
      else
        {
         statusText="LOWER DONE - Press X to place the trade reference point.";
         Alert("TrendMap: LOWER DONE. Press X and place your trade reference point.");
        }
     }
  }

void ReportResult(const string text,const bool popup)
  {
   resultText=text;
   Print("TrendMap: ",text);
   if(popup)
      Alert("TrendMap: ",text);
      //XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
  }

bool TradingPermitted()
  {
   return TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) &&
          MQLInfoInteger(MQL_TRADE_ALLOWED) &&
          AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) &&
          AccountInfoInteger(ACCOUNT_TRADE_EXPERT);
  }

void ManualEntry(const bool buy)
  {
   string side=(buy ? " BUY" : "SELL");//MAN
   //XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
   // Clicks queued by a double-click must not open a second position.
   if(lastManualTick>0 && GetTickCount64()-lastManualTick<1000)
      return;
   if(!TradingPermitted())
     {
      ReportResult(side+" blocked: enable Algo Trading and check account permissions.",true);
      return;
     }
   if((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
     {
      ReportResult(side+" blocked: a hedging account is required.",true);
      return;
     }
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick) || tick.bid<=0 || tick.ask<=0)
     {
      ReportResult(side+" blocked: no valid market quote.",true);
      return;
     }
   double tickSize=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   double volumeStep=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(tickSize<=0 || volumeStep<=0 ||
      FixedLots<SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN) ||
      FixedLots>SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX) ||
      MathAbs(FixedLots/volumeStep-MathRound(FixedLots/volumeStep))>1e-7)
     {
      ReportResult(side+" blocked: invalid lot size for this symbol.",true);
      return;
     }
   double entry=(buy ? tick.ask : tick.bid);
   double sl=buy ? PriceDown(entry-StopLossPoints*_Point,tickSize)
                 : PriceUp(entry+StopLossPoints*_Point,tickSize);
   double tp=buy ? PriceUp(entry+TakeProfitPoints*_Point,tickSize)
                 : PriceDown(entry-TakeProfitPoints*_Point,tickSize);
   double minimum=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)*_Point;
   if(sl<=0 || tp<=0 ||
      (buy ? (tick.bid-sl<minimum || tp-tick.bid<minimum)
           : (sl-tick.ask<minimum || tick.ask-tp<minimum)))
     {
      ReportResult(side+" blocked: SL/TP is inside the broker's minimum stop distance.",true);
      return;
     }
//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX  OK     
   bool sent=buy ? trade.Buy(FixedLots,_Symbol,0,sl,tp,"EXPRESS")
                 : trade.Sell(FixedLots,_Symbol,0,sl,tp,"EXPREXX");//MAN
//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
   lastManualTick=GetTickCount64();
   uint result=trade.ResultRetcode();
   if(sent && (result==TRADE_RETCODE_DONE || result==TRADE_RETCODE_PLACED ||
               result==TRADE_RETCODE_DONE_PARTIAL))
      ReportResult(side+" accepted, lot "+LotText()+".",false);
   else
      ReportResult(side+" not confirmed: "+trade.ResultRetcodeDescription()+
                   ". Check the Trade tab before clicking again.",true);
  }

bool IsProfitable(const ulong ticket)
  {
   if(!PositionSelectByTicket(ticket))
      return false;
   double net=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
   if(!HistorySelectByPosition(PositionGetInteger(POSITION_IDENTIFIER)))
      return false;
   double charges=0;
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
     {
      ulong deal=HistoryDealGetTicket(i);
      charges+=HistoryDealGetDouble(deal,DEAL_COMMISSION)+HistoryDealGetDouble(deal,DEAL_FEE);
     }
   // Allow for closing costs matching the charges already paid.
   return net+2.0*charges>0;
  }

void ClosePositions(const bool profitsOnly)
  {
   string action=(profitsOnly ? "CLOSE PROFITS" : "CLOSE ALL");
   if(!profitsOnly)
     {
      // Pause first, so the EA cannot reopen what is being closed.
      autoPaused=true;
      if(GlobalVariableSet(StateName("pause"),1)==0)
         Print("TrendMap: could not save the pause state: ",GetLastError());
      GlobalVariablesFlush();
     }
   if(!TradingPermitted())
     {
      ReportResult(action+" failed: Algo Trading or account permission is off. Close manually.",true);
      return;
     }
   ulong tickets[];
   int total=0,failed=0,closed=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0)
        {
         failed++;
         continue;
        }
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol ||
         (ulong)PositionGetInteger(POSITION_MAGIC)!=MagicNumber)
         continue;
      ArrayResize(tickets,total+1);
      tickets[total++]=ticket;
     }
   for(int i=0;i<total;i++)
     {
      if(profitsOnly && !IsProfitable(tickets[i]))
         continue;
      bool sent=trade.PositionClose(tickets[i]);
      uint result=trade.ResultRetcode();
      if(sent && (result==TRADE_RETCODE_DONE || result==TRADE_RETCODE_PLACED))
         closed++;
      else
        {
         failed++;
         Print("TrendMap: close failed for #",tickets[i],": ",trade.ResultRetcodeDescription());
        }
     }
   string text=action+": "+IntegerToString(closed)+" close request(s) accepted, "+
               IntegerToString(failed)+" failed.";
   if(!profitsOnly)
     {
      int pending=0;
      for(int i=OrdersTotal()-1;i>=0;i--)
         if(OrderGetTicket(i)>0 && OrderGetString(ORDER_SYMBOL)==_Symbol &&
            (ulong)OrderGetInteger(ORDER_MAGIC)==MagicNumber)
            pending++;
      text+=" Auto entries PAUSED until you confirm a new X.";
      if(pending>0)
         text+=" "+IntegerToString(pending)+" pending order(s) remain and can still fill.";
     }
   ReportResult(text,failed>0 || !profitsOnly);
  }

void MoveX(const int direction)
  {
   if(pickLine>=0 || selectedXTime<=0 || selectedXPrice<=0)
     {
      ReportResult("Place and confirm X before using X - UP / X - DOWN.",false);
      return;
     }
   double tickSize=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   if(tickSize<=0)
     {
      ReportResult("X not moved: symbol tick size unavailable.",false);
      return;
     }
   double price=selectedXPrice+direction*XStepPoints*_Point;
   price=(direction>0 ? PriceUp(price,tickSize) : PriceDown(price,tickSize));
   if(price<=0)
      return;
   selectedXPrice=price;
   if(!SaveX())
      return;
   if(AutoFollowX)
     {
      xOffsetPoints+=direction*XStepPoints;
      if(GlobalVariableSet(StateName("xoff"),xOffsetPoints)==0)
         Print("TrendMap: could not save the X offset: ",GetLastError());
     }
   GlobalVariablesFlush();
   ReportResult("X moved "+(direction>0 ? "UP" : "DOWN")+" to "+
                DoubleToString(selectedXPrice,_Digits)+".",false);
   // Refresh the buttons now; this can open a trade if the new X meets the rules.
   Process();
  }

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id==CHARTEVENT_OBJECT_CLICK)
     {
      for(int i=0;i<7;i++)
         if(sparam==Name("sar"+IntegerToString(i)) ||
            (i<4 && sparam==Name("session"+IntegerToString(i))))
           {
            ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
            return;
           }
     }
   if(id==CHARTEVENT_OBJECT_CLICK && (sparam==Name("xUp") || sparam==Name("xDown")))
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      MoveX(sparam==Name("xUp") ? 1 : -1);
      Render();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK &&
      (sparam==Name("manualBuy") || sparam==Name("manualSell") ||
       sparam==Name("closeProfit") || sparam==Name("closeAll")))
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      if(sparam==Name("manualBuy") || sparam==Name("manualSell"))
         ManualEntry(sparam==Name("manualBuy"));
      else
         ClosePositions(sparam==Name("closeProfit"));
      Render();
      return;
     }
   if(id==CHARTEVENT_CHART_CHANGE)
     {
      Render();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && sparam==Name("reset"))
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      int answer=MessageBox("Clear B, D and X and restart setup?\n\n"+
                            "Open positions, pending orders, EA inputs and safety locks "+
                            "will not be changed.","TrendMap - Reset setup",
                            MB_YESNO|MB_ICONQUESTION);
      if(answer==IDYES)
        {
         selectedXTime=0;
         selectedXPrice=0;
         if(!SaveX())
            return;
         for(int i=0;i<4;i++)
           {
            pointTime[i]=0;
            pointPrice[i]=0;
            if(!SavePoint(i))
               return;
           }
         xOffsetPoints=0;
         GlobalVariableDel(StateName("xoff"));
         GlobalVariablesFlush();
         ObjectDelete(0,Name("marker"));
         pickLine=-1;
         pickCount=0;
         markerDragged=false;
         ResetScan();
         statusText="Setup cleared. Press B to start a new setup.";
        }
      Render();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK &&
      (sparam==Name("buttonB") || sparam==Name("buttonD") || sparam==Name("buttonX")))
     {
      StartSelection(sparam==Name("buttonB") ? 0 : sparam==Name("buttonD") ? 2 : 4);
      Render();
      return;
     }
   if(id==CHARTEVENT_OBJECT_DRAG && sparam==Name("marker") && pickLine>=0)
     {
      markerDragged=true;
      statusText="Marker placed. Press CONFIRM POINT.";
      Render();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && sparam==Name("confirm"))
     {
      ConfirmMarker();
      Render();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && sparam==Name("cancel") && pickLine>=0)
     {
      ObjectDelete(0,Name("marker"));
      pickLine=-1;
      markerDragged=false;
      statusText="Selection canceled. Start that step again.";
      Render();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK &&
      (sparam==Name("monitor") || sparam==Name("signal") || sparam==Name("action") ||
       sparam==Name("floating") || sparam==Name("maxPips") || sparam==Name("equity") ||
       sparam==Name("clock") || sparam==Name("swap")))
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      return;
     }
  }
//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX END XXXXXXXXXXXXXXXXXXXXXXXXXX