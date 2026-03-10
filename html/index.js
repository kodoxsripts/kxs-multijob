let currentJobs = {};
let activeJob = '';
let onDuty = false;
let side = 'right';
let maxJobs = 3;

const iconMap = {
    police: 'fa-solid fa-shield-halved',
    ambulance: 'fa-solid fa-heart-pulse',
    mechanic: 'fa-solid fa-wrench',
    trucker: 'fa-solid fa-truck-fast',
    judge: 'fa-solid fa-scale-balanced',
    taxi: 'fa-solid fa-taxi',
    tow: 'fa-solid fa-truck-pickup',
    realestate: 'fa-solid fa-house-chimney',
    reporter: 'fa-solid fa-tower-broadcast',
    lawyer: 'fa-solid fa-gavel',
    garbage: 'fa-solid fa-recycle',
    vineyard: 'fa-solid fa-wine-glass',
    bus: 'fa-solid fa-bus-simple',
    cardealer: 'fa-solid fa-car',
    banker: 'fa-solid fa-landmark',
    fishing: 'fa-solid fa-fish',
    miner: 'fa-solid fa-helmet-safety',
    farmer: 'fa-solid fa-wheat-awn',
    pilot: 'fa-solid fa-plane',
    doj: 'fa-solid fa-building-columns'
};

window.addEventListener('message', function(event) {
    const d = event.data;
    if (d.action === 'sendjobs') {
        currentJobs = d.jobs || {};
        activeJob = d.activeJob || '';
        onDuty = d.onDuty || false;
        side = d.side || 'right';
        maxJobs = d.maxJobs || 3;
        openMenu();
    }
    if (d.action === 'updatejobs') {
        if (d.jobs) currentJobs = d.jobs;
        if (activeJob && currentJobs[activeJob] === undefined) {
            var keys = Object.keys(currentJobs);
            activeJob = keys.length > 0 ? keys[0] : '';
        }
        render();
    }
    if (d.action === 'updatejob') {
        if (d.activeJob) activeJob = d.activeJob;
        if (d.onDuty !== undefined) onDuty = d.onDuty;
        if (d.jobs) currentJobs = d.jobs;
        render();
    }
});

document.addEventListener('keydown', function(e) {
    if (e.key === 'Escape') closeMenu();
});

function openMenu() {
    var c = document.getElementById('container');
    c.classList.remove('hidden', 'left', 'right');
    c.classList.add(side);
    render();
}

function closeMenu() {
    document.getElementById('container').classList.add('hidden');
    post('closemenu', {});
}

function post(name, data) {
    fetch('https://kxs-multijob/' + name, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data)
    });
}

function getIcon(name) {
    return iconMap[name] || 'fa-solid fa-briefcase';
}

function fmtName(n) {
    return n ? n.replace(/_/g, ' ').replace(/\b\w/g, function(c) { return c.toUpperCase(); }) : 'None';
}

window.onerror = function(msg, url, line) {
    console.log('[kxs] JS ERROR: ' + msg + ' at line ' + line);
};

function render() {
    try {
        var activeName = document.getElementById('active-name');
        var activeIcon = document.getElementById('active-icon');
        var countText = document.getElementById('count-text');
        var dutyPill = document.getElementById('duty-pill');
        var dutyDot = document.getElementById('duty-dot');
        var dutyText = document.getElementById('duty-text');
        var jobList = document.getElementById('job-list');

        activeName.textContent = fmtName(activeJob);
        activeIcon.className = getIcon(activeJob);

        var jobCount = Object.keys(currentJobs).length;
        var headerSub = document.getElementById('header-sub');
        if (jobCount >= maxJobs) {
            countText.textContent = jobCount + ' / ' + maxJobs;
            countText.style.color = '#ef4444';
            headerSub.innerHTML = '<span id="count-text" style="color:#ef4444;font-weight:600;">' + jobCount + ' / ' + maxJobs + '</span> slots used <span style="background:#ef4444;color:#fff;font-size:9px;padding:1px 6px;border-radius:4px;margin-left:5px;font-weight:700;">MAX</span>';
        } else {
            countText.textContent = jobCount + ' / ' + maxJobs;
            countText.style.color = '#3b82f6';
        }

        dutyPill.className = onDuty ? 'on' : 'off';
        dutyPill.id = 'duty-pill';
        dutyText.textContent = onDuty ? 'On Duty' : 'Off Duty';

        jobList.innerHTML = '';

        if (jobCount === 0) {
            jobList.innerHTML = '<div class="empty-state">' +
                '<div class="empty-icon"><i class="fa-solid fa-folder-open"></i></div>' +
                '<div class="empty-title">No Jobs Saved</div>' +
                '<div class="empty-sub">Your saved jobs will appear here</div>' +
                '</div>';
            return;
        }

        var keys = Object.keys(currentJobs);
        var activeFirst = keys.sort(function(a, b) {
            if (a === activeJob) return -1;
            if (b === activeJob) return 1;
            return 0;
        });

        for (var i = 0; i < activeFirst.length; i++) {
            var name = activeFirst[i];
            var grade = currentJobs[name];
            var isActive = name === activeJob;

            var html = '<div class="job-icon-sm"><i class="' + getIcon(name) + '"></i></div>' +
                '<div class="job-details"><div class="job-title">' + fmtName(name) + '</div><div class="job-meta">Grade ' + grade + '</div></div>' +
                '<div class="job-right">';

            if (isActive) {
                html += '<span class="badge-active">Active</span>';
            } else {
                html += '<button class="btn-icon use-btn" id="sel-' + name + '" data-job="' + name + '" data-grade="' + grade + '"><i class="fa-solid fa-right-left"></i></button>';
            }
            html += '<button class="btn-icon del-btn" id="del-' + name + '" data-deljob="' + name + '"><i class="fa-solid fa-trash-can"></i></button>';
            html += '</div>';

            var card = document.createElement('div');
            card.className = 'job-card' + (isActive ? ' active' : '');
            if (!isActive) {
                card.setAttribute('data-switchjob', name);
                card.setAttribute('data-switchgrade', String(grade));
                card.style.cursor = 'pointer';
            }
            card.style.animationDelay = (i * 0.04) + 's';
            card.innerHTML = html;
            jobList.appendChild(card);
        }
        console.log('[kxs] Rendered ' + activeFirst.length + ' job cards');
    } catch(e) {
        console.log('[kxs] render() error: ' + e.message);
    }
}

document.onclick = function(e) {
    try {
        var el = e.target;
        var maxDepth = 10;
        var depth = 0;
        while (el && depth < maxDepth) {
            if (el.getAttribute) {
                if (el.getAttribute('data-job')) {
                    var job = el.getAttribute('data-job');
                    var grade = parseInt(el.getAttribute('data-grade') || '0', 10);
                    console.log('[kxs] Switch clicked: ' + job + ' grade: ' + grade);
                    post('selectjob', { name: job, grade: grade });
                    activeJob = job;
                    render();
                    return;
                }
                if (el.getAttribute('data-deljob')) {
                    var djob = el.getAttribute('data-deljob');
                    console.log('[kxs] Delete clicked: ' + djob);
                    post('removejob', { name: djob });
                    delete currentJobs[djob];
                    if (activeJob === djob) activeJob = '';
                    render();
                    return;
                }
                if (el.getAttribute('data-switchjob')) {
                    var sjob = el.getAttribute('data-switchjob');
                    var sgrade = parseInt(el.getAttribute('data-switchgrade') || '0', 10);
                    console.log('[kxs] Card clicked to switch: ' + sjob);
                    post('selectjob', { name: sjob, grade: sgrade });
                    activeJob = sjob;
                    render();
                    return;
                }
            }
            el = el.parentNode;
            depth++;
        }
    } catch(e2) {
        console.log('[kxs] click handler error: ' + e2.message);
    }
};

function toggleDuty() {
    fetch('https://kxs-multijob/toggleduty', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    }).then(function(r) { return r.json(); }).then(function(data) {
        if (data && data.success) {
            onDuty = data.onDuty;
            render();
            console.log('[kxs] Duty toggled: ' + onDuty);
        } else {
            console.log('[kxs] Duty toggle denied');
        }
    }).catch(function(e) {
        console.log('[kxs] Duty toggle error: ' + e.message);
    });
}
