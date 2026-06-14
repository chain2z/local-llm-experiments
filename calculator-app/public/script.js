let display = document.getElementById('result');
let currentInput = '';
let historyList = document.getElementById('history-list');
let errorMessage = document.getElementById('error-message');

// Update display
function updateDisplay(value) {
    display.value = value;
}

// Show inline validation and network errors
function showError(message) {
    errorMessage.textContent = message;
}

function clearError() {
    errorMessage.textContent = '';
}

// Append to display
function appendToDisplay(value) {
    if (value === '=') {
        calculate();
        return;
    }
    
    currentInput += value;
    clearError();
    updateDisplay(currentInput);
}

// Clear display
function clearDisplay() {
    currentInput = '';
    clearError();
    updateDisplay('');
}

// Backspace function
function backspace() {
    currentInput = currentInput.slice(0, -1);
    clearError();
    updateDisplay(currentInput);
}

function parseExpression(input) {
    const numberPattern = '-?(?:\\d+\\.?\\d*|\\.\\d+)';
    const match = input.replace(/\s+/g, '').match(new RegExp(`^(${numberPattern})([+\\-*/])(${numberPattern})$`));

    if (!match) {
        throw new Error('Enter a simple expression like 2+3.');
    }

    const left = Number(match[1]);
    const operator = match[2];
    const right = Number(match[3]);

    if (!Number.isFinite(left) || !Number.isFinite(right)) {
        throw new Error('Both operands must be valid numbers.');
    }

    if (operator === '/' && right === 0) {
        throw new Error('Cannot divide by zero.');
    }

    return { left, operator, right };
}

// Calculate result
async function calculate() {
    clearError();
    if (currentInput === '') {
        showError('Enter a calculation first.');
        return;
    }
    
    try {
        const { left, operator, right } = parseExpression(currentInput);

        // Map operators for our API
        let apiOperation = '';
        switch(operator) {
            case '+': apiOperation = 'add'; break;
            case '-': apiOperation = 'subtract'; break;
            case '*': apiOperation = 'multiply'; break;
            case '/': apiOperation = 'divide'; break;
            default: throw new Error('Unsupported operation.');
        }
        
        const response = await fetch('/calculate', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                operation: apiOperation,
                a: left,
                b: right
            })
        });
        
        const result = await response.json();
        
        if (response.ok) {
            currentInput = result.result.toString();
            updateDisplay(currentInput);
            loadHistory();
        } else {
            updateDisplay('Error');
            showError(result.error || 'Calculation failed.');
        }
    } catch (error) {
        updateDisplay('Error');
        showError(error.message || 'Network error. Please try again.');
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
