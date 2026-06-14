let display = document.getElementById('result');
let currentInput = '';
let historyList = document.getElementById('history-list');

// Update display
function updateDisplay(value) {
    display.value = value;
}

// Append to display
function appendToDisplay(value) {
    if (value === '=') {
        calculate();
        return;
    }
    
    currentInput += value;
    updateDisplay(currentInput);
}

// Clear display
function clearDisplay() {
    currentInput = '';
    updateDisplay('');
}

// Backspace function
function backspace() {
    currentInput = currentInput.slice(0, -1);
    updateDisplay(currentInput);
}

// Calculate result
async function calculate() {
    if (currentInput === '') return;
    
    try {
        // Parse the expression
        let operation = '';
        let a = '';
        let b = '';
        let operandFound = false;
        
        for (let i = 0; i < currentInput.length; i++) {
            const char = currentInput[i];
            if (['+', '-', '*', '/'].includes(char)) {
                if (!operandFound) {
                    operation = char;
                    a = b;
                    b = '';
                    operandFound = true;
                } else {
                    // If we find another operator, calculate first
                    b += char;
                }
            } else {
                b += char;
            }
        }
        
        // Map operators for our API
        let apiOperation = '';
        switch(operation) {
            case '+': apiOperation = 'add'; break;
            case '-': apiOperation = 'subtract'; break;
            case '*': apiOperation = 'multiply'; break;
            case '/': apiOperation = 'divide'; break;
            default: return;
        }
        
        const response = await fetch('/calculate', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                operation: apiOperation,
                a: parseFloat(a),
                b: parseFloat(b)
            })
        });
        
        const result = await response.json();
        
        if (response.ok) {
            currentInput = result.result.toString();
            updateDisplay(currentInput);
            loadHistory();
        } else {
            updateDisplay('Error');
            console.error(result.error);
        }
    } catch (error) {
        updateDisplay('Error');
        console.error(error);
    }
}

// Load history
async function loadHistory() {
    try {
        const response = await fetch('/history');
        const history = await response.json();
        
        historyList.innerHTML = '';
        history.forEach(item => {
            const historyItem = document.createElement('div');
            historyItem.className = 'history-item';
            
            let operationSymbol = '';
            switch(item.operation) {
                case 'add': operationSymbol = '+'; break;
                case 'subtract': operationSymbol = '-'; break;
                case 'multiply': operationSymbol = '×'; break;
                case 'divide': operationSymbol = '÷'; break;
            }
            
            historyItem.textContent = `${item.a} ${operationSymbol} ${item.b} = ${item.result}`;
            historyList.appendChild(historyItem);
        });
    } catch (error) {
        console.error('Error loading history:', error);
    }
}

// Keyboard support
document.addEventListener('keydown', (event) => {
    const key = event.key;
    
    if (/[0-9+\-*/.]/.test(key)) {
        appendToDisplay(key);
    } else if (key === 'Enter' || key === '=') {
        calculate();
    } else if (key === 'Escape') {
        clearDisplay();
    } else if (key === 'Backspace') {
        backspace();
    }
});

// Load history on startup
loadHistory();

// Periodic history refresh
setInterval(loadHistory, 5000);
