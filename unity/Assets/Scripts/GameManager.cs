using System;
using System.Collections;
using FlutterUnityIntegration;
using UnityEngine;
using UnityEngine.SceneManagement;

public class GameManager : MonoBehaviour
{
    public static GameManager Instance { get; private set; }

    [Header("Character References")]
    [SerializeField] private GameObject timoObject;
    [SerializeField] private GameObject miloObject;

    [Header("Level Spawn Points (Index 0..4 = Level 1..5)")]
    [SerializeField] private Transform[] levelSpawnPoints = new Transform[5];

    private UnityMessageManager messageManager;
    private string selectedCharacter = "Timo";
    private int activeLevel = 1;

    private void Awake()
    {
        if (Instance != null && Instance != this)
        {
            Destroy(gameObject);
            return;
        }

        Instance = this;
        DontDestroyOnLoad(gameObject);

        EnsureMessageManager();
        ApplyCharacterVisibility(selectedCharacter);
    }

    private void Start()
    {
        SendMessageToFlutter("UNITY_READY:" + Application.unityVersion);
    }

    private void EnsureMessageManager()
    {
        if (messageManager == null)
        {
            messageManager = GetComponent<UnityMessageManager>();
        }

        if (messageManager == null)
        {
            messageManager = FindFirstObjectByType<UnityMessageManager>();
        }

        if (messageManager == null)
        {
            messageManager = gameObject.AddComponent<UnityMessageManager>();
        }
    }

    public void SetPlayerCharacter(string characterName)
    {
        selectedCharacter = string.IsNullOrWhiteSpace(characterName)
            ? "Timo"
            : characterName.Trim();

        ApplyCharacterVisibility(selectedCharacter);

        PlayerPrefs.SetString("active_character", selectedCharacter);
        PlayerPrefs.Save();

        SendMessageToFlutter("CHARACTER_SET:" + selectedCharacter);
    }

    public void LoadLevel(string levelString)
    {
        if (!int.TryParse(levelString, out int level) || level < 1 || level > 5)
        {
            SendMessageToFlutter("LEVEL_ERROR:invalid_level");
            return;
        }

        activeLevel = level;
        PlayerPrefs.SetInt("active_level", activeLevel);
        PlayerPrefs.Save();
        if (ChallengeManager.Instance != null)
        {
            ChallengeManager.Instance.StartLevel(activeLevel.ToString());
        }

        string levelSceneName = "Level_" + activeLevel;
        if (Application.CanStreamedLevelBeLoaded(levelSceneName))
        {
            StartCoroutine(LoadLevelSceneRoutine(levelSceneName));
            return;
        }

        MoveActiveCharacterToSpawn(activeLevel);
        SendMessageToFlutter("LEVEL_LOADED:" + activeLevel + ":" + SceneManager.GetActiveScene().name);
    }

    public void SetGraphics(string graphics)
    {
        if (string.IsNullOrWhiteSpace(graphics) || QualitySettings.names.Length == 0)
        {
            return;
        }

        int targetIndex = graphics.Trim().ToLowerInvariant() switch
        {
            "low" or "rendah" => 0,
            "medium" or "sedang" => 1,
            "high" or "tinggi" => 2,
            _ => 1
        };

        targetIndex = Mathf.Clamp(targetIndex, 0, QualitySettings.names.Length - 1);
        QualitySettings.SetQualityLevel(targetIndex, true);
        SendMessageToFlutter("GRAPHICS_SET:" + QualitySettings.names[targetIndex]);
    }

    public void SetFPS(string fpsString)
    {
        if (!int.TryParse(fpsString, out int fps))
        {
            return;
        }

        if (fps != 30 && fps != 60 && fps != 120)
        {
            return;
        }

        QualitySettings.vSyncCount = 0;
        Application.targetFrameRate = fps;
        SendMessageToFlutter("FPS_SET:" + fps);
    }

    public void BackToFlutter()
    {
        SendMessageToFlutter("EXIT_TO_MENU");
    }

    public void CompleteLevel(string starsString)
    {
        if (!int.TryParse(starsString, out int stars))
        {
            stars = 0;
        }

        CompleteLevel(stars);
    }

    public void CompleteLevel(int stars)
    {
        int clampedStars = Mathf.Clamp(stars, 0, 3);
        SendMessageToFlutter($"LEVEL_COMPLETE:{activeLevel}:{clampedStars}");
    }

    public void SendChallengeEventToFlutter(string message)
    {
        SendMessageToFlutter(message);
    }

    private IEnumerator LoadLevelSceneRoutine(string sceneName)
    {
        AsyncOperation op = SceneManager.LoadSceneAsync(sceneName, LoadSceneMode.Single);
        while (op != null && !op.isDone)
        {
            yield return null;
        }

        EnsureMessageManager();
        ApplyCharacterVisibility(selectedCharacter);
        MoveActiveCharacterToSpawn(activeLevel);
        SendMessageToFlutter("LEVEL_LOADED:" + activeLevel + ":" + sceneName);
    }

    private void ApplyCharacterVisibility(string characterName)
    {
        if (CharacterManager.Instance != null)
        {
            CharacterManager.Instance.SetCharacter(characterName);
            return;
        }

        bool isMilo = string.Equals(characterName, "milo", StringComparison.OrdinalIgnoreCase);

        if (timoObject != null)
        {
            timoObject.SetActive(!isMilo);
        }

        if (miloObject != null)
        {
            miloObject.SetActive(isMilo);
        }
    }

    private void MoveActiveCharacterToSpawn(int level)
    {
        int spawnIndex = level - 1;
        if (levelSpawnPoints == null || spawnIndex < 0 || spawnIndex >= levelSpawnPoints.Length)
        {
            return;
        }

        Transform spawn = levelSpawnPoints[spawnIndex];
        if (spawn == null)
        {
            return;
        }

        if (CharacterManager.Instance != null)
        {
            CharacterManager.Instance.MoveCharacterTo(spawn);
            return;
        }

        GameObject activeChar = string.Equals(selectedCharacter, "milo", StringComparison.OrdinalIgnoreCase)
            ? miloObject
            : timoObject;

        if (activeChar != null)
        {
            activeChar.transform.SetPositionAndRotation(spawn.position, spawn.rotation);
        }
    }

    private void SendMessageToFlutter(string message)
    {
        EnsureMessageManager();
        if (messageManager != null)
        {
            messageManager.SendMessageToFlutter(message);
        }
    }
}