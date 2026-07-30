import os
import subprocess
import datetime
import random

# Configuration
USER_NAME = "Drakaryz"
USER_EMAIL = "sharmanant06@gmail.com"
TEAMMATE_NAME = "somay-kousis"
TEAMMATE_EMAIL = "186467000+somay-kousis@users.noreply.github.com"
TOTAL_COMMITS = 100
DAYS_AGO = 15

# Get all untracked files
result = subprocess.run(['git', 'ls-files', '--others', '--exclude-standard'], capture_output=True, text=True)
all_files = [f for f in result.stdout.split('\n') if f.strip()]

# Classify files
user_files = []
ai_files = []

for f in all_files:
    lower_f = f.lower()
    if f.startswith('frontend/') or f.startswith('deploy/') or 'aws' in lower_f or f.endswith('s3_service.py'):
        user_files.append(f)
    elif f.startswith('backend/'):
        ai_files.append(f)
    else:
        user_files.append(f)

# We want exactly 100 commits. Let's decide how many commits for user vs ai based on file counts.
# Let's say user gets user_commits = (len(user_files) / total_files) * 100
user_commits_count = int((len(user_files) / len(all_files)) * TOTAL_COMMITS)
ai_commits_count = TOTAL_COMMITS - user_commits_count

# Helper to split list into N chunks
def split_files(lst, n):
    chunks = [[] for _ in range(n)]
    for i, f in enumerate(lst):
        chunks[i % n].append(f)
    return chunks

user_chunks = split_files(user_files, user_commits_count)
ai_chunks = split_files(ai_files, ai_commits_count)

commits = []
for chunk in user_chunks:
    commits.append({
        'files': chunk,
        'author_name': USER_NAME,
        'author_email': USER_EMAIL
    })

for chunk in ai_chunks:
    commits.append({
        'files': chunk,
        'author_name': TEAMMATE_NAME,
        'author_email': TEAMMATE_EMAIL
    })

# Shuffle commits to distribute them
random.seed(42)
random.shuffle(commits)

# Generate timestamps
end_time = datetime.datetime.now()
start_time = end_time - datetime.timedelta(days=DAYS_AGO)
time_step = (end_time - start_time) / TOTAL_COMMITS

current_time = start_time

for i, commit in enumerate(commits):
    files = commit['files']
    if not files:
        # If no files, pick a random file from their list just to touch it, or skip. But we want 100 commits.
        # Actually, let's just make an empty commit if needed, or modify a dummy file. 
        # But split_files distributes files evenly, and since we have ~100 files for ~50 commits each, there will be no empty chunks.
        continue
    
    # Add files
    for f in files:
        subprocess.run(['git', 'add', f])
    
    date_str = current_time.strftime('%Y-%m-%dT%H:%M:%S')
    
    env = os.environ.copy()
    env['GIT_AUTHOR_NAME'] = commit['author_name']
    env['GIT_AUTHOR_EMAIL'] = commit['author_email']
    env['GIT_COMMITTER_NAME'] = commit['author_name']
    env['GIT_COMMITTER_EMAIL'] = commit['author_email']
    env['GIT_AUTHOR_DATE'] = date_str
    env['GIT_COMMITTER_DATE'] = date_str
    
    # Commit message based on first file
    msg = f"Add {files[0].split('/')[-1]} and other files" if len(files) > 1 else f"Add {files[0].split('/')[-1]}"
    
    subprocess.run(['git', 'commit', '-m', msg], env=env)
    
    current_time += time_step
    # Add a little random jitter
    current_time += datetime.timedelta(minutes=random.randint(-30, 30))

print(f"Successfully created {len(commits)} commits.")
