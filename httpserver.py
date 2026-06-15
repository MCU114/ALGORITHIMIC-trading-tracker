from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import IBgatwayAPI

#### edit this to connect to IBKR API
api = {"ip": "127.0.0.1", 
        "port": 7497, 
        "clientid": 926}



# Initialize an empty list to act as a database
csvdatabase = []
with open(r"C:\Users\Ken\Desktop\backtest result\database.csv") as csvfile:
    string = csvfile.read().replace("'", '"')
    csvdatabase = json.loads(string)
    print(type(csvdatabase),csvdatabase)


def position_database(database,positions):

    opened_positions = []
    closed_positions = []
    edited_positions = []

    database_tickets = []
    positions_tickets =[]

    for db_position in database:
        database_tickets.append(db_position['ticket'])
    
    for each_position in positions:
        positions_tickets.append(each_position['ticket'])


    # New entries in positions
    for eachticket in positions_tickets:
        if eachticket not in database_tickets:
            opened_positions.append(eachticket)

    
    # Deleted entries in database
    for eachticket in database_tickets:
        if eachticket not in positions_tickets:
            closed_positions.append(eachticket)

    

    # Edited entries
    for each_database_ticket in database:
        for each_position_ticket in positions:
            if each_database_ticket['ticket'] == each_position_ticket['ticket']:
                if (each_database_ticket['sl'] != each_position_ticket['sl']) or (each_database_ticket['tp'] != each_position_ticket['tp']):
                    edited_positions.append(each_database_ticket['ticket'])


    #### new opened positions
    print('opened:')
    for each in opened_positions:
        for eachposition in positions:
            if each == eachposition['ticket']:

                print(each_position)
                
                contract = {"symbol": each_position['symbol'][:3], 
                            "secType": "CASH", 
                            "exchange": "IDEALPRO", 
                            "currency":each_position['symbol'][3:]}

                order = {"action": each_position['type'].upper(), 
                        "tif": "GTC", 
                        "orderType": "MKT", 
                        "totalQuantity": each_position['volume']*100000}
                
                print(contract)
                print(order)
                IBgatwayAPI.placing_orders(api,contract,order)
        

    #### new closed positions
    print('closed:')
    for each in closed_positions:
        for database_position in database:
            if each == database_position['ticket']:
                
                print(database_position)
                contract = {"symbol": database_position['symbol'][:3], 
                            "secType": "CASH", 
                            "exchange": "IDEALPRO", 
                            "currency":database_position['symbol'][3:]}
                
                if database_position['type'].upper() == "BUY":
                    close_action = "SELL"
                elif database_position['type'].upper() == "SELL":
                    close_action = "BUY"

                order = {"action": close_action, 
                        "tif": "GTC", 
                        "orderType": "MKT", 
                        "totalQuantity": database_position['volume']*100000}
                
                print(contract)
                print(order)
                IBgatwayAPI.placing_orders(api,contract,order)


    print('edited:')
    for each in edited_positions:
        print(each)
    

    global csvdatabase
    csvdatabase = positions
    with open(r"C:\Users\Ken\Desktop\backtest result\database.csv",'w') as csvfile:
        csvfile.write(str(positions))

    


class RequestHandler(BaseHTTPRequestHandler):

        
    def do_GET(self):
        print("----GET---------------------------")
        self.send_response(200)
        self.send_header('Content-type', 'application/json')
        self.end_headers()
        
        # Return the current contents of the "database" list
        self.wfile.write(json.dumps(csvdatabase).encode('utf-8'))

        

    def do_POST(self):
        print("----POST---------------------------")
        content_length = int(self.headers['Content-Length'])
        post_data = self.rfile.read(content_length)

        json_data = post_data.decode('utf-8').rstrip('\x00')
        
        # Parse the JSON data
        try:
            positions = json.loads(json_data)
            for each in positions:
                print(each)
            position_database(csvdatabase,positions)


            response_message = b'Data received and stored'
        except json.JSONDecodeError:
            response_message = b'Invalid JSON data'
            self.send_response(400)
            self.end_headers()
            self.wfile.write(response_message)
            return

        # Send a response back to the client
        self.send_response(200)
        self.send_header('Content-type', 'text/plain')
        self.end_headers()
        self.wfile.write(response_message)

        


def run(server_class=HTTPServer, handler_class=RequestHandler, ip = "0.0.0.0", port=5000):
    server_address = (ip, port)
    httpd = server_class(server_address, handler_class)
    print(f'Starting server on port {port}...')
    httpd.serve_forever()


if __name__ == "__main__":
    run(server_class=HTTPServer, handler_class=RequestHandler, ip = "192.168.0.60", port=5000)