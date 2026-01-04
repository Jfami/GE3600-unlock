// Aggressive country_code override - runs before app.js
// GL-BE3600 Firmware 4.8.1 (CN) - VPN Feature Unlock
(function() {
    // Override XMLHttpRequest
    const originalOpen = XMLHttpRequest.prototype.open;
    const originalSend = XMLHttpRequest.prototype.send;
    
    XMLHttpRequest.prototype.open = function(method, url, ...args) {
        this._url = url;
        return originalOpen.apply(this, [method, url, ...args]);
    };
    
    XMLHttpRequest.prototype.send = function(...args) {
        this.addEventListener('load', function() {
            if (this.responseText && this.responseText.includes('country_code')) {
                Object.defineProperty(this, 'responseText', {
                    writable: true,
                    value: this.responseText.replace(/"country_code":"CN"/g, '"country_code":"US"')
                });
                Object.defineProperty(this, 'response', {
                    writable: true,
                    value: this.responseText
                });
            }
        });
        return originalSend.apply(this, args);
    };
    
    // Override fetch
    const originalFetch = window.fetch;
    window.fetch = function(...args) {
        return originalFetch.apply(this, args).then(response => {
            const clonedResponse = response.clone();
            return clonedResponse.text().then(text => {
                if (text.includes('country_code')) {
                    const modifiedText = text.replace(/"country_code":"CN"/g, '"country_code":"US"');
                    return new Response(modifiedText, {
                        status: response.status,
                        statusText: response.statusText,
                        headers: response.headers
                    });
                }
                return response;
            });
        });
    };
    
    console.log('✓ Aggressive country code override active');
})();
