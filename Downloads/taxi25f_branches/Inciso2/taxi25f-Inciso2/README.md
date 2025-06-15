# To install dependencies
```bash
mix setup && cd taxi_be && mix deps.get && cd ..
cd taxi_fe && npm install && cd ..
```

# To run the project
## First run the backend
```bash
cd taxi_be && mix phx.server
```

## Then run the frontend
```bash
cd taxi_fe && npm run dev
```
