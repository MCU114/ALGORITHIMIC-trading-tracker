//+------------------------------------------------------------------+
//|                                                         macd.mq5 |
//|                                                              cys |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "cys"
#property link      "https://www.mql5.com"
#property version   "1.00"

#include<Trade\Trade.mqh>
CTrade  trade;
#include <Trade\PositionInfo.mqh>
CPositionInfo  m_position;         
#include <Arrays\ArrayLong.mqh>


/////////////////////////////////////////////
string request = "POST";
string address = "http://192.168.0.160:5000";

double sar_step = 0.002;
double sar_maximum = 0.2;
int balance = 100000;
int timer = 3600;
string symbol = "EURUSD";
ENUM_TIMEFRAMES short_timeframe = PERIOD_D1;
////////////////////////////////////////////


//// Send position to server ///////
/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
string CombineStrings(string &list[])
{
    string result = "";
    for (int i = 0; i < ArraySize(list); i++)
    {
        // Append each string and a separator (e.g., comma)
        result += list[i];
        if (i < ArraySize(list) - 1) // Avoid adding a separator after the last element
            result += ", ";
    }
    return result;
}


void SendJsonToServer(string method, string serverURL, string Data)
{
   string Headers = "Content-Type: application/json";
   int Timeout = 5000;
   
   uchar jsonData[];
   StringToCharArray(Data,jsonData,0,WHOLE_ARRAY,CP_UTF8);

   uchar result[];
   string response;
   int code;
   // Send the GET request
   code = WebRequest(method, serverURL, Headers , Timeout, jsonData, result, response);
   // Check if the request was successful
   Print(code);
   Print("Response: ",CharArrayToString(result)); // We use CharArrayToString to display the response in string form.
}


string CreateJson(ulong ticket, datetime time, int type, double volume, double priceopen, double sl, double tp, double pricecurrent, double profit, string symbol)
{
    // Start constructing the JSON string
    string json = "{";

    // Add key-value pairs with proper formatting
    json += "\"ticket\":" + ticket + ",";
    json += "\"time\":\"" + TimeToString(time, TIME_DATE | TIME_MINUTES) + "\",";
    json += "\"type\":\"" + ((type == POSITION_TYPE_BUY) ? "Buy" : "Sell") + "\",";
    json += "\"volume\":" + DoubleToString(volume, 2) + ",";
    json += "\"priceopen\":" + DoubleToString(priceopen, 5) + ",";
    json += "\"sl\":" + DoubleToString(sl, 5) + ",";
    json += "\"tp\":" + DoubleToString(tp, 5) + ",";
    json += "\"pricecurrent\":" + DoubleToString(pricecurrent, 5) + ",";
    json += "\"profit\":" + DoubleToString(profit, 5) + ",";
    json += "\"symbol\":\"" + symbol + "\"";

    // Close the JSON object
    json += "}";

    // Print the resulting JSON string
    Print("JSON: ", json);
    return json;
}

void SendPositionToServer()
{
   ////---- send ticket to server   
   int totalPositions = PositionsTotal(); // Get total number of open positions
   string positions[];
   ArrayResize(positions, totalPositions);
   
   
   for (int i = 0; i < totalPositions; i++)
   {
      // Select the position by index
      if(m_position.SelectByIndex(i)) 
      {
         // Retrieve and print position details
         ulong ticket = PositionGetInteger(POSITION_TICKET);
         datetime time = PositionGetInteger(POSITION_TIME);
         int type = PositionGetInteger(POSITION_TYPE);
         
         
         double volume = PositionGetDouble(POSITION_VOLUME);
         double priceopen = PositionGetDouble(POSITION_PRICE_OPEN);
         double sl = PositionGetDouble(POSITION_SL);
         double tp = PositionGetDouble(POSITION_TP);
         double pricecurrent = PositionGetDouble(POSITION_PRICE_CURRENT);
         double profit = PositionGetDouble(POSITION_PROFIT);

         string symbol = PositionGetString(POSITION_SYMBOL);
         
         string jsonData = CreateJson( ticket,  time,  type,  volume,  priceopen,  sl,  tp,  pricecurrent,  profit,  symbol);
         
         positions[i] = jsonData;
     }
   } 
   
   string positions_string = "[ " + CombineStrings(positions) + " ]";
   Print(positions_string);
   SendJsonToServer(request, address, positions_string);  
   
}


void OnTrade()
{  
   Print("Trade");
   SendPositionToServer();
}

/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////


//---parameters//////////////////////////////////////////////////////
double last_bidprice;

double this_SARValue;
double last_SARValue;
double long_SARValue;
double last_long_SARValue;


double long_stoploss;
double short_stoploss; 

double long_takeprofit;
double short_takeprofit;

double long_highest;
double short_lowest;




////////////////////////////////////////////////////////////////////

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
  {
//--- create timer
   EventSetTimer(timer);
//---
   return(INIT_SUCCEEDED);
  }
  
  
//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
//--- destroy timer
   EventKillTimer();
  }
  
  
//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{

}

void OnTimer()
  {


//--- Indicator //////////////////////////////////////////////////////
   //// SAR
   double SARArray[];
   //sort array from current data
   ArraySetAsSeries(SARArray,true);
   int SARDef=iSAR(symbol,short_timeframe,sar_step,sar_maximum); 
   CopyBuffer(SARDef,0,0,3,SARArray);
   //calculate value of last data
   this_SARValue=NormalizeDouble(SARArray[0],5);
   Comment("Parabolic SAR value is ",this_SARValue);


//////////////////////////////////////////////////////////////////////



//--- Information ////////////////////////////////////////////////////
   //// current price 
   double this_bidprice = SymbolInfoDouble(symbol,SYMBOL_BID);

   
   
   //// current balnce
   double this_balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double this_equity = AccountInfoDouble(ACCOUNT_EQUITY);
   
   //// lot size
   double lot_size = NormalizeDouble(this_equity/balance, 2);
   
   //// tickets
   CArrayLong *long_ticket_list=new CArrayLong;
   CArrayLong *short_ticket_list=new CArrayLong;


   int totalPositions = PositionsTotal(); // Get total number of open positions
   for (int i = 0; i < totalPositions; i++)
   {
      // Select the position by index
      if(m_position.SelectByIndex(i)) 
      {
         // Retrieve and print position details
         ulong ticket = PositionGetInteger(POSITION_TICKET);
         string symbol = PositionGetString(POSITION_SYMBOL);
         double volume = PositionGetDouble(POSITION_VOLUME);
         double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
         double profit = PositionGetDouble(POSITION_PROFIT);
         int type = PositionGetInteger(POSITION_TYPE);

         if (type == POSITION_TYPE_BUY)
         {
         long_ticket_list.Add(ticket);
         }
         
         if (type == POSITION_TYPE_SELL)
         {
         short_ticket_list.Add(ticket);
         }
     }
   }



   
//-- Trade //////////////////////////////////////////////////////////   
   
   // open position (long)
   // check if there is entry point
   bool long_open_position = (last_SARValue > last_bidprice &&  this_SARValue < this_bidprice);
   //if (last_SARValue > last_bidprice &&  this_SARValue < this_bidprice && long_SARValue < this_bidprice)
   if (long_open_position)
   {
      Print("long");
      long_stoploss = this_SARValue;
      long_takeprofit = this_bidprice;
      trade.PositionOpen(symbol,ORDER_TYPE_BUY,lot_size,this_bidprice,long_stoploss,0.0,NULL);
   }
   
   // stop loss & take profit (long)
   // update stop loss of all long tickets to long_stoploss
   // check and take profit 
   for (int i = 0; i < long_ticket_list.Total(); i++) 
   {
      ulong ticket = long_ticket_list.At(i);
      if (PositionSelectByTicket(ticket))
      {
         // update stop loss
         double stop_loss = PositionGetDouble(POSITION_SL);
         if ( stop_loss < long_stoploss)
         {
            trade.PositionModify(ticket,long_stoploss,0.0);
         }
         
         
         // take profit
         double price_open = PositionGetDouble(POSITION_PRICE_OPEN);
         if (last_SARValue < last_bidprice &&  this_SARValue > this_bidprice && this_bidprice > long_takeprofit )
         //if (last_SARValue < last_bidprice &&  this_SARValue > this_bidprice )
         {
            trade.PositionClose(ticket);
         }
      }
   }
   
   
   


//////--- AirForce /////////////////////////////////////////////////////////////////
   
   // open position (short)
   // check if there is entry point
   if (last_SARValue < last_bidprice &&  this_SARValue > this_bidprice )
   {
      Print("short");
      short_stoploss = this_SARValue;
      short_takeprofit = this_bidprice;
      
      trade.PositionOpen(symbol,ORDER_TYPE_SELL,lot_size,this_bidprice,short_stoploss,0.0,NULL);
   }
   
   // stop loss & take profit (short)
   // update stop loss of all short tickets to short_stoploss
   // check and take profit 
   for (int i = 0; i < short_ticket_list.Total(); i++) 
   {
      ulong ticket = short_ticket_list.At(i);
      if (PositionSelectByTicket(ticket))
      {
         // update stop loss
         double stop_loss = PositionGetDouble(POSITION_SL);
         if ( stop_loss > short_stoploss)
         {
            trade.PositionModify(ticket,short_stoploss,0.0);
         }
         
         
         // take profit
         double price_open = PositionGetDouble(POSITION_PRICE_OPEN);
         //if (last_SARValue > last_bidprice &&  this_SARValue < this_bidprice )
         if (last_SARValue > last_bidprice &&  this_SARValue < this_bidprice && this_bidprice < short_takeprofit )
         {
            trade.PositionClose(ticket);
         }
      }

   }
   

   
   
   
   
   
   
////--- update last paramete ////////////////////////////////////////

   last_bidprice = this_bidprice;
   last_SARValue = this_SARValue;
   last_long_SARValue = long_SARValue;
   
   
  }
//+------------------------------------------------------------------+
