from ibapi.client import *
from ibapi.wrapper import *
from ibapi.contract import *
from ibapi.order import *
from ibapi.execution import *






def placing_orders(api, contract, order):


  api_ip = api["ip"]
  api_port = api["port"]
  api_clientid = api["clientid"]

  contract_symbol = contract["symbol"]
  contract_secType = contract["secType"]   
  contract_exchange = contract["exchange"]
  contract_currency = contract["currency"]
  
  order_action = order["action"]
  order_tif = order["tif"]
  order_orderType = order["orderType"]
  order_totalQuantity = order["totalQuantity"]

  class placing_orders_app(EClient, EWrapper):


    def __init__(self):
      EClient.__init__(self, self)


    def nextValidId(self, orderId: OrderId):

      mycontract = Contract()
      mycontract.symbol = contract_symbol
      mycontract.secType = contract_secType    
      mycontract.exchange = contract_exchange
      mycontract.currency = contract_currency

      self.reqContractDetails(orderId, mycontract)

    def contractDetails(self, reqId: int, contractDetails: ContractDetails):
      print(contractDetails.contract)

      myorder = Order()
      myorder.orderId = reqId
      myorder.action = order_action
      myorder.tif = order_tif
      myorder.orderType = order_orderType
      # myorder.lmtPrice = 144.80
      myorder.totalQuantity = order_totalQuantity

      self.placeOrder(myorder.orderId, contractDetails.contract, myorder)


    def openOrder(self, orderId: OrderId, contract: Contract, order: Order, orderState: OrderState):
      print(f"openOrder. orderId: {orderId}, contract: {contract}, order: {order}")
      print()

    def orderStatus(self, orderId: OrderId, status: str, filled: Decimal, remaining: Decimal, avgFillPrice: float, permId: int, parentId: int, lastFillPrice: float, clientId: int, whyHeld: str, mktCapPrice: float):
      print(f"orderId: {orderId}, status: {status}, filled: {filled}, remaining: {remaining}, avgFillPrice: {avgFillPrice}, permId: {permId}, parentId: {parentId}, lastFillPrice: {lastFillPrice}, clientId: {clientId}, whyHeld: {whyHeld}, mktCapPrice: {mktCapPrice}")
      print()
      if status == "Filled":
        self.disconnect()

    def execDetails(self, reqId: int, contract: Contract, execution: Execution):
      print(f"reqId: {reqId}, contract: {contract}, execution: {execution}")
      print()


  app = placing_orders_app()
  app.connect(api_ip, api_port, api_clientid)
  #### run the app
  app.run()







if __name__ == "__main__":
  api = {"ip": "127.0.0.1", 
        "port": 7497, 
        "clientid": 926}

  contract = {"symbol": "USD", 
              "secType": "CASH", 
              "exchange": "IDEALPRO", 
              "currency":"JPY"}

  order = {"action": "Sell", 
          "tif": "GTC", 
          "orderType": "MKT", 
          "totalQuantity": 10000}

  placing_orders(api,contract,order)
