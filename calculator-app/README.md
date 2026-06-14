# Simple Calculator App

A full-stack calculator application with both frontend and backend components running locally on localhost.

## Features

- Basic arithmetic operations (addition, subtraction, multiplication, division)
- Responsive design that works on different screen sizes
- Calculation history display
- Keyboard support for input
- Error handling (e.g., division by zero)
- Support for decimal numbers
- Clear button to reset calculations

## Requirements

- Node.js (v18 or higher recommended)
- npm (usually included with Node.js)

## Installation

1. Clone or download this repository
2. Navigate to the project directory:
   ```
   cd calculator-app
   ```

3. Install dependencies:
   ```
   npm.cmd install
   ```

   If PowerShell blocks `npm`, use `npm.cmd` as shown above.

## Running the Application

To start the calculator:

```
npm.cmd start
```

The application will be available at http://localhost:3000

To run on a different port:

```
$env:PORT=3001; npm.cmd start
```

## Testing

```
npm.cmd test
```

## API Endpoints

- `GET /` - Serve the main HTML page
- `POST /calculate` - Perform calculation operations
  - Parameters: operation (add, subtract, multiply, divide), a, b
  - Returns: result of the calculation
- `GET /history` - Retrieve calculation history

## File Structure

```
calculator-app/
├── server.js          # Main server file with Express setup
├── package.json       # Project dependencies and scripts
├── public/
│   ├── index.html     # Main HTML page
│   ├── style.css      # CSS styling
│   └── script.js      # JavaScript functionality
└── README.md
```

## Technical Details

- Backend: Node.js with Express framework
- Frontend: Pure HTML, CSS, and JavaScript (no frameworks)
- All communication between frontend and backend happens via HTTP requests
- All components run on localhost at port 3000
- The frontend is served from the same localhost server

## License

MIT. See the repository `LICENSE` file.
