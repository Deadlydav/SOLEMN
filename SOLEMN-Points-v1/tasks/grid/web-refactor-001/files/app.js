(function (global) {
  function rotateBackups(backups, keep) {
    var sorted = backups.slice().sort(function (a, b) {
      return new Date(b.date) - new Date(a.date);
    });
    return sorted.slice(0, keep);
  }

  function renderBackups(container, backups) {
    container.innerHTML = '';
    backups.forEach(function (b) {
      var row = document.createElement('div');
      row.className = 'backup-row';
      var name = document.createElement('span');
      name.className = 'cell name';
      name.textContent = b.name;
      var size = document.createElement('span');
      size.className = 'cell size';
      size.textContent = b.size;
      var date = document.createElement('span');
      date.className = 'cell date';
      date.textContent = b.date;
      row.appendChild(name);
      row.appendChild(size);
      row.appendChild(date);
      container.appendChild(row);
    });
  }

  global.BackupApp = {
    rotateBackups: rotateBackups,
    renderBackups: renderBackups
  };
})(window);
