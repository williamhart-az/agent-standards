# Install Quarto
wget https://github.com/quarto-dev/quarto-cli/releases/latest/download/quarto-linux-amd64.deb
sudo dpkg -i quarto-linux-amd64.deb

# Install TinyTeX (for PDF rendering via LaTeX)
quarto install tinytex

# Make scripts executable
chmod +x scripts/*.sh

# Test render
cd binder && quarto render