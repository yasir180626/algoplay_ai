using FlutterUnityIntegration;
using UnityEngine;

public class GameManager : MonoBehaviour
{
    private UnityMessageManager messageManager;

    private string selectedCharacter = "Timo";
    private int activeLevel = 1;

    private void Awake()
    {
        messageManager = GetComponent<UnityMessageManager>();
        if (messageManager == null)
        {
            Debug.LogError(
                "GameManager requires a UnityMessageManager component.",
                this
            );
        }
    }

    public void SetPlayerCharacter(string characterName)
    {
        selectedCharacter = characterName;
        Debug.Log("Karakter aktif: " + selectedCharacter);

        // TODO: Activate the selected Timo or Milo character prefab.
    }

    public void LoadLevel(string levelString)
    {
        if (int.TryParse(levelString, out int level) && level >= 1 && level <= 5)
        {
            activeLevel = level;
            Debug.Log("Memuat level: " + activeLevel);

            // TODO: Load the scene or configuration for activeLevel.
        }
    }

    public void SetGraphics(string graphics)
    {
        Debug.Log("Grafis: " + graphics);

        // TODO: Apply the selected graphics quality.
    }

    public void SetFPS(string fpsString)
    {
        if (int.TryParse(fpsString, out int fps) && (fps == 30 || fps == 60))
        {
            Application.targetFrameRate = fps;
        }
    }

    public void BackToFlutter()
    {
        SendMessageToFlutter("EXIT_TO_MENU");
    }

    public void CompleteLevel(int stars)
    {
        SendMessageToFlutter($"LEVEL_COMPLETE:{activeLevel}:{stars}");
    }

    private void SendMessageToFlutter(string message)
    {
        if (messageManager != null)
        {
            messageManager.SendMessageToFlutter(message);
        }
    }
}
